package ParcelHubInterfaces {
    doc
    /* Interface view of ParcelHub (module S5).
     * Messages: the data contracts that cross component boundaries.
     * Ports: the API contracts that components offer or use.
     * Interfaces: the connections between ports, with their message flows.
     */

    private import ParcelHubFoundation::*;

    // ==================================================================
    // Messages (data contracts)
    // ==================================================================
    package Messages {
        private import ScalarValues::*;

        enum def CompartmentSize {
            enum small;
            enum medium;
            enum large;
        }

        enum def DoorState {
            enum locked;
            enum unlocked;
            enum open;
            enum jammed;
        }

        // --- Carrier API (synchronous, HTTPS and JSON) ---
        item def BookingRequest {
            doc /* A courier company asks for a compartment for one parcel. */
            attribute parcelId : String;
            attribute size : CompartmentSize;
            attribute recipientPhone : String;
            attribute preferredLockerId : String [0..1];
        }

        item def BookingResponse {
            doc /* An accepted booking names its locker and compartment. A rejected one does not. */
            attribute bookingId : String;
            attribute accepted : Boolean;
            attribute lockerId : String [0..1];
            attribute compartmentNumber : Integer [0..1];
            assert constraint {
                not accepted or
                (SequenceFunctions::size(lockerId) == 1 and SequenceFunctions::size(compartmentNumber) == 1)
            }
        }

        // --- Locker to cloud link (asynchronous, MQTT) ---
        item def BookingConfirmed {
            doc /* The cloud reserves a compartment for a booking. */
            attribute bookingId : String;
            attribute compartmentNumber : Integer;
        }

        item def DepositEvent {
            doc /* A parcel is in the locker. The validity of the code counts from depositedAt. */
            attribute bookingId : String;
            attribute compartmentNumber : Integer;
            attribute depositedAt : Time::DateTime;
        }

        item def CollectionEvent {
            doc /* A parcel is collected. An offline locker can report it late, so it carries the time. */
            attribute bookingId : String;
            attribute collectedOffline : Boolean;
            attribute collectedAt : Time::DateTime;
        }

        item def SyncRequest {
            doc /* The locker asks for what it missed while it was offline. */
            attribute lockerId : String;
        }

        item def Heartbeat {
            attribute lockerId : String;
            attribute firmwareVersion : String;
        }

        item def CodeIssued {
            doc
            /* The cloud sends the hash of a new pickup code to the locker.
             * The cloud never sends a code to a locker in clear text. The locker checks
             * expiresAt against its own clock, so a code also expires offline.
             */
            attribute bookingId : String;
            attribute codeHash : String;
            attribute compartmentNumber : Integer;
            attribute expiresAt : Time::DateTime;
        }

        item def UnlockCommand {
            attribute compartmentNumber : Integer;
        }

        // --- Inside the locker ---
        item def CodeEntered {
            attribute code : String;
        }

        item def CodeCheckResult {
            attribute isValid : Boolean;
            attribute compartmentNumber : Integer [0..1];
        }

        item def ScreenMessage {
            attribute text : String;
        }

        item def DoorStatus {
            attribute compartmentNumber : Integer;
            attribute doorState : DoorState;
        }

        // --- Cloud internals and external messaging ---
        item def DomainEvent {
            doc /* An event that one cloud service publishes for others. */
            attribute eventType : String;
            attribute bookingId : String;
        }

        item def CodeRequested specializes DomainEvent {
            doc /* The booking service asks for a pickup code. */
            attribute recipientPhone : String;
        }

        item def CodeGenerated specializes DomainEvent {
            doc /* A pickup code exists. The event carries its hash only. */
            attribute codeHash : String;
            attribute compartmentNumber : Integer;
        }

        item def PickupCodeReady {
            doc
            /* A pickup code on its way to the recipient. In the cloud, no other
             * message carries a code in clear text, and no service stores it (SR-07).
             */
            attribute bookingId : String;
            attribute recipientPhone : String;
            attribute pickupCode : String;
        }

        item def Notification {
            attribute recipientPhone : String;
            attribute text : String;
        }

        item def ParcelQuery {
            attribute recipientPhone : String;
        }

        enum def ParcelState {
            enum announced;
            enum inLocker;
            enum collected;
            enum expired;
            enum returned;
        }

        item def ParcelInfo {
            doc /* The state of a parcel. It cannot carry the pickup code, because only a hash is stored. */
            attribute bookingId : String;
            attribute lockerId : String;
            attribute parcelState : ParcelState;
        }
    }

    // ==================================================================
    // Ports (API contracts)
    // ==================================================================
    package Ports {
        private import Messages::*;

        port def CarrierApi {
            doc
            /* Booking API for courier companies, seen from the provider side.
             * A client uses the conjugated port ~CarrierApi.
             */
            in item bookingRequest : BookingRequest;
            out item bookingResponse : BookingResponse;
        }

        port def RecipientApi {
            doc /* API for the recipient mobile app, seen from the provider side. */
            in item parcelQuery : ParcelQuery;
            out item parcelInfo : ParcelInfo;
        }

        port def LockerCloudPort {
            doc
            /* Asynchronous link between a locker and the cloud, seen from the locker.
             * The cloud side uses the conjugated port ~LockerCloudPort.
             */
            out item depositEvent : DepositEvent;
            out item collectionEvent : CollectionEvent;
            out item heartbeat : Heartbeat;
            out item syncRequest : SyncRequest;
            in item bookingConfirmed : BookingConfirmed;
            in item codeIssued : CodeIssued;
            in item remoteUnlock : UnlockCommand;
        }

        port def TouchPanelPort {
            doc /* The touchscreen, seen from the locker software. */
            in item codeEntered : CodeEntered;
            out item screenMessage : ScreenMessage;
        }

        port def CodeCheckPort {
            doc /* Request side of the in-process code check. */
            out item codeEntered : CodeEntered;
            in item result : CodeCheckResult;
        }

        port def DoorControlPort {
            doc /* Command side of door control. The receiver of the commands uses ~DoorControlPort. */
            out item unlock : UnlockCommand;
            in item status : DoorStatus;
        }

        port def EventPublisher {
            doc
            /* Publish side of the cloud event bus. Subscribers use ~EventPublisher.
             * An event of a more specific type, such as CodeRequested, is a DomainEvent too.
             */
            out item domainEvent : DomainEvent;
        }

        port def PickupPublisher {
            doc
            /* Sends a pickup code to the one service that tells the recipient.
             * It is separate from EventPublisher, so that a new subscriber to the
             * code events never receives a code.
             */
            out item pickupCodeReady : PickupCodeReady;
        }

        port def NotificationPort {
            doc /* Send side of the SMS and push-notification gateway. */
            out item notification : Notification;
        }
    }

    // ==================================================================
    // Interfaces (port-to-port connections with flows)
    // ==================================================================
    package Interfaces {
        private import Messages::*;
        private import Ports::*;

        interface def CarrierApiInterface {
            @Protocol { kind = ProtocolKind::https; version = "REST over HTTP/2"; }
            end port client : ~CarrierApi;
            end port provider : CarrierApi;

            flow of BookingRequest from client.bookingRequest to provider.bookingRequest;
            flow of BookingResponse from provider.bookingResponse to client.bookingResponse;
        }

        interface def RecipientApiInterface {
            @Protocol { kind = ProtocolKind::https; version = "REST over HTTP/2"; }
            end port client : ~RecipientApi;
            end port provider : RecipientApi;

            flow of ParcelQuery from client.parcelQuery to provider.parcelQuery;
            flow of ParcelInfo from provider.parcelInfo to client.parcelInfo;
        }

        interface def LockerCloudInterface {
            @Protocol { kind = ProtocolKind::mqtt; version = "5.0"; }
            end port locker : LockerCloudPort;
            end port cloud : ~LockerCloudPort;

            flow of DepositEvent from locker.depositEvent to cloud.depositEvent;
            flow of CollectionEvent from locker.collectionEvent to cloud.collectionEvent;
            flow of Heartbeat from locker.heartbeat to cloud.heartbeat;
            flow of SyncRequest from locker.syncRequest to cloud.syncRequest;
            flow of BookingConfirmed from cloud.bookingConfirmed to locker.bookingConfirmed;
            flow of CodeIssued from cloud.codeIssued to locker.codeIssued;
            flow of UnlockCommand from cloud.remoteUnlock to locker.remoteUnlock;
        }

        interface def CodeCheckInterface {
            @Protocol { kind = ProtocolKind::inProcess; version = "1"; }
            end port requester : CodeCheckPort;
            end port checker : ~CodeCheckPort;

            flow of CodeEntered from requester.codeEntered to checker.codeEntered;
            flow of CodeCheckResult from checker.result to requester.result;
        }

        interface def DoorRequestInterface {
            doc /* Requests between software components. Only the driver talks to the hardware. */
            @Protocol { kind = ProtocolKind::inProcess; version = "1"; }
            end port requester : DoorControlPort;
            end port manager : ~DoorControlPort;

            flow of UnlockCommand from requester.unlock to manager.unlock;
            flow of DoorStatus from manager.status to requester.status;
        }

        interface def DoorControlInterface {
            @Protocol { kind = ProtocolKind::gpio; version = "1"; }
            end port controller : DoorControlPort;
            end port driver : ~DoorControlPort;

            flow of UnlockCommand from controller.unlock to driver.unlock;
            flow of DoorStatus from driver.status to controller.status;
        }

        interface def EventChannel {
            @Protocol { kind = ProtocolKind::eventBus; version = "CloudEvents 1.0"; }
            end port publisher : EventPublisher;
            end port subscriber : ~EventPublisher;

            flow of DomainEvent from publisher.domainEvent to subscriber.domainEvent;
        }

        interface def PickupChannel {
            @Protocol { kind = ProtocolKind::eventBus; version = "CloudEvents 1.0"; }
            end port publisher : PickupPublisher;
            end port subscriber : ~PickupPublisher;

            flow of PickupCodeReady from publisher.pickupCodeReady to subscriber.pickupCodeReady;
        }
    }
}
