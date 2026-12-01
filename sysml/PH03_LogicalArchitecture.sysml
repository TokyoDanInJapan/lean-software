package ParcelHubLogicalArchitecture {
    doc
    /* Logical architecture of ParcelHub (module S4).
     * LockerSoftware: the firmware that runs in each locker.
     * CloudServices:  the back-end services.
     * Clients:        user-facing applications that ParcelHub builds.
     * ParcelHubPlatform: the white-box design of the ParcelHubSystem black box.
     */

    private import ScalarValues::*;
    private import ParcelHubFoundation::*;
    private import ParcelHubInterfaces::Ports::*;
    private import ParcelHubInterfaces::Interfaces::*;

    // ==================================================================
    // Locker software (edge)
    // ==================================================================
    package LockerSoftware {

        part def TouchScreenUi specializes Component {
            @SoftwareComponent { kind = ComponentKind::firmware; technology = "Qt/QML"; owningTeam = "Edge"; }
            port panel : TouchPanelPort;
            port codeCheck : CodeCheckPort;
            attribute :>> processingTime = 0.15 [SI::s];
            attribute :>> memoryFootprintMiB = 120;
        }

        part def CodeCache specializes Component {
            @SoftwareComponent { kind = ComponentKind::dataStore; technology = "SQLite"; owningTeam = "Edge"; }
            doc
            /* Local store of pickup-code hashes. The locker can check codes
             * without the cloud for as long as the entries are retained.
             */
            attribute retention :> ISQ::duration default 72 [SI::h];
            attribute storesHashesOnly : Boolean default true;
            attribute :>> memoryFootprintMiB = 32;
        }

        part def AccessControl specializes Component {
            @SoftwareComponent { kind = ComponentKind::firmware; technology = "Rust"; owningTeam = "Edge"; }
            doc /* Hashes the entered code, looks it up in the cache and checks its expiry. */
            port codeCheck : ~CodeCheckPort;
            port doorRequests : DoorControlPort;
            ref part cache : CodeCache;
            attribute :>> processingTime = 0.05 [SI::s];
            attribute :>> memoryFootprintMiB = 16;
        }

        part def CompartmentController {
            doc /* The software representation of one compartment and its lifecycle. */
            attribute compartmentNumber : Integer;
            ref port doorCommands : DoorControlPort;
            ref port cloudMessages : LockerCloudPort;
            exhibit state lifecycle : ParcelHubBehaviour::CompartmentLifecycle {
                attribute :>> compartmentNumber = CompartmentController::compartmentNumber;
                ref port :>> doorControl = doorCommands;
                ref port :>> cloudLink = cloudMessages;
            }
        }

        part def CompartmentManager specializes Component {
            @SoftwareComponent { kind = ComponentKind::firmware; technology = "Rust"; owningTeam = "Edge"; }
            port requests : ~DoorControlPort;
            port doors : DoorControlPort;
            ref port cloudMessages : LockerCloudPort;
            part compartments : CompartmentController [1..*] {
                ref port :>> doorCommands = doors;
                ref port :>> cloudMessages = CompartmentManager::cloudMessages;
            }
            attribute :>> processingTime = 0.02 [SI::s];
            attribute :>> memoryFootprintMiB = 24;
        }

        part def DoorDriver specializes Component {
            @SoftwareComponent { kind = ComponentKind::firmware; technology = "C"; owningTeam = "Edge"; }
            doc /* Drives the electromagnetic locks and reads the door sensors. */
            port control : ~DoorControlPort;
            attribute actuationTime :> ISQ::duration default 0.8 [SI::s];
            attribute :>> memoryFootprintMiB = 8;
        }

        part def CloudConnector specializes Component {
            @SoftwareComponent { kind = ComponentKind::firmware; technology = "Rust"; owningTeam = "Edge"; }
            doc /* Keeps the MQTT session to the cloud and buffers events while offline. */
            port cloudLink : LockerCloudPort;
            attribute :>> memoryFootprintMiB = 40;
        }

        part def LockerFirmware specializes Component {
            @SoftwareComponent { kind = ComponentKind::firmware; technology = "Embedded Linux"; owningTeam = "Edge"; }
            doc /* All software that runs on one locker unit. */

            // Boundary ports
            port touchPanel : TouchPanelPort;
            port cloudLink : LockerCloudPort;

            // Internal components
            part ui : TouchScreenUi;
            part accessControl : AccessControl {
                ref part :>> cache = codeCache;
            }
            part codeCache : CodeCache;
            part compartmentManager : CompartmentManager {
                ref port :>> cloudMessages = cloudConnector.cloudLink;
            }
            part doorDriver : DoorDriver;
            part cloudConnector : CloudConnector;

            // Delegation from boundary ports to internal ports
            bind touchPanel = ui.panel;
            bind cloudLink = cloudConnector.cloudLink;

            // Internal interfaces
            interface : CodeCheckInterface connect ui.codeCheck to accessControl.codeCheck;
            interface : DoorRequestInterface connect accessControl.doorRequests to compartmentManager.requests;
            interface : DoorControlInterface connect compartmentManager.doors to doorDriver.control;
            connect cloudConnector to codeCache;

            // Behaviour (module S6)
            perform action collectParcel : ParcelHubBehaviour::CollectParcelFlow;
            perform action depositParcel : ParcelHubBehaviour::DepositParcelFlow;
            attribute lockerId : String;
            exhibit state operatingMode : ParcelHubBehaviour::LockerOperatingMode {
                attribute :>> lockerId = LockerFirmware::lockerId;
                ref port :>> cloudLink = LockerFirmware::cloudLink;
            }

            // Analysis: the unlock path runs on the locker, with no cloud round trip
            attribute unlockLatency :> ISQ::duration =
                ui.processingTime + accessControl.processingTime +
                compartmentManager.processingTime + doorDriver.actuationTime;

            attribute :>> memoryFootprintMiB =
                ui.memoryFootprintMiB + accessControl.memoryFootprintMiB +
                codeCache.memoryFootprintMiB + compartmentManager.memoryFootprintMiB +
                doorDriver.memoryFootprintMiB + cloudConnector.memoryFootprintMiB;
        }
    }

    // ==================================================================
    // Cloud services (back end)
    // ==================================================================
    package CloudServices {

        part def ApiGateway specializes Component {
            @SoftwareComponent { kind = ComponentKind::gateway; technology = "Envoy"; owningTeam = "Platform"; }
            port carrierApi : CarrierApi;
            port recipientApi : RecipientApi;
            attribute availability : Real default 0.9995;
            attribute :>> processingTime = 0.01 [SI::s];
        }

        part def BookingService specializes Component {
            @SoftwareComponent { kind = ComponentKind::service; technology = "Kotlin"; owningTeam = "Parcels"; }
            doc /* Owns bookings and the lifecycle of each parcel. */
            port fleetEvents : ~EventPublisher;
            port events : EventPublisher;
            // The cloud back end binds the lifetime to the access code service.
            attribute codeLifetime :> ISQ::duration;
            attribute availability : Real default 0.999;
            attribute :>> processingTime = 0.2 [SI::s];
            exhibit state parcelLifecycle : ParcelHubBehaviour::ParcelLifecycle {
                attribute :>> codeValidity = codeLifetime;
            }
        }

        part def AccessCodeService specializes Component {
            @SoftwareComponent { kind = ComponentKind::service; technology = "Go"; owningTeam = "Security"; }
            doc /* Generates pickup codes, stores only their hashes and sets how long they stay valid. */
            port bookingEvents : ~EventPublisher;
            port codeEvents : EventPublisher;
            port pickupMessages : PickupPublisher;
            attribute codeValidity :> ISQ::duration default 72 [SI::h];
            attribute storesHashesOnly : Boolean default true;
            attribute :>> processingTime = 0.1 [SI::s];
        }

        part def NotificationService specializes Component {
            @SoftwareComponent { kind = ComponentKind::service; technology = "Kotlin"; owningTeam = "Parcels"; }
            port pickupMessages : ~PickupPublisher;
            port outbound : NotificationPort;
            attribute dispatchDelay :> ISQ::duration default 20 [SI::s];
            attribute :>> processingTime = 0.2 [SI::s];
        }

        part def LockerFleetService specializes Component {
            @SoftwareComponent { kind = ComponentKind::service; technology = "Go"; owningTeam = "Edge"; }
            doc /* Terminates the MQTT links to all lockers and relays their events. */
            port lockers : ~LockerCloudPort;
            port fleetEvents : EventPublisher;
            port codeEvents : ~EventPublisher;
            attribute :>> processingTime = 0.1 [SI::s];
        }

        part def ParcelDatabase specializes Component {
            @SoftwareComponent { kind = ComponentKind::dataStore; technology = "PostgreSQL"; owningTeam = "Platform"; }
            attribute availability : Real default 0.9999;
        }

        part def CloudBackend specializes Component {
            doc /* All ParcelHub cloud services and their internal wiring. */

            // Boundary ports
            port carrierApi : CarrierApi;
            port recipientApi : RecipientApi;
            port lockers : ~LockerCloudPort;
            port messaging : NotificationPort;

            // Services
            part gateway : ApiGateway;
            part bookings : BookingService {
                attribute :>> codeLifetime = accessCodes.codeValidity;
            }
            part accessCodes : AccessCodeService;
            part notifications : NotificationService;
            part fleet : LockerFleetService;
            part database : ParcelDatabase;

            // Delegation
            bind carrierApi = gateway.carrierApi;
            bind recipientApi = gateway.recipientApi;
            bind lockers = fleet.lockers;
            bind messaging = notifications.outbound;

            // Synchronous calls
            connect gateway to bookings;
            connect bookings to database;
            connect accessCodes to database;

            // Asynchronous events: deposit -> new code -> notify recipient and update locker
            interface : EventChannel connect fleet.fleetEvents to bookings.fleetEvents;
            interface : EventChannel connect bookings.events to accessCodes.bookingEvents;
            interface : PickupChannel connect accessCodes.pickupMessages to notifications.pickupMessages;
            interface : EventChannel connect accessCodes.codeEvents to fleet.codeEvents;

            // Analysis
            attribute availability : Real =
                gateway.availability * bookings.availability * database.availability;

            // A default value, so that a specialisation can add steps to the path (module S4 exercise).
            attribute notificationDelay :> ISQ::duration default
                fleet.processingTime + bookings.processingTime + accessCodes.processingTime +
                notifications.processingTime + notifications.dispatchDelay;
        }
    }

    // ==================================================================
    // Client applications
    // ==================================================================
    package Clients {
        part def OperatorPortal specializes Component {
            @SoftwareComponent { kind = ComponentKind::webApp; technology = "TypeScript and React"; owningTeam = "Operations"; }
            doc /* Web application for operators to monitor lockers and manage faults. */
        }
    }

    // ==================================================================
    // White-box design of the system of interest
    // ==================================================================
    part def ParcelHubPlatform specializes ParcelHubContext::ParcelHubSystem {
        doc
        /* The design that realises the ParcelHubSystem black box.
         * The logical view shows one representative locker. The deployment
         * view (PH06) sets how many locker units exist.
         */

        part locker : LockerSoftware::LockerFirmware;
        part cloud : CloudServices::CloudBackend;
        part operatorPortal : Clients::OperatorPortal;

        // Delegation from the black-box ports to the design
        bind carrierApi = cloud.carrierApi;
        bind recipientApi = cloud.recipientApi;
        bind touchPanel = locker.touchPanel;
        bind messaging = cloud.messaging;

        interface lockerLink : LockerCloudInterface connect locker.cloudLink to cloud.lockers;
        connect operatorPortal to cloud;

        // Black-box properties, computed from the design
        attribute :>> doorOpenLatency = locker.unlockLatency;
        attribute :>> notificationDelay = cloud.notificationDelay;
        attribute :>> codeValidity = cloud.accessCodes.codeValidity;
        attribute :>> offlineAutonomy = locker.codeCache.retention;
        attribute :>> apiAvailability = cloud.availability;
        attribute :>> codesStoredInClear =
            not (cloud.accessCodes.storesHashesOnly and locker.codeCache.storesHashesOnly);
    }
}
