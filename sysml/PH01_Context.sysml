package ParcelHubContext {
    doc
    /* Context view of ParcelHub (module S2).
     * The system of interest is a black box. This package shows who and what
     * interacts with it, through which external interfaces, and why (use cases).
     */

    private import ScalarValues::*;
    private import ParcelHubInterfaces::Ports::*;

    // ==================================================================
    // System of interest (black box)
    // ==================================================================
    part def ParcelHubSystem {
        doc
        /* ParcelHub as a black box. The ports are the external interfaces.
         * The attributes are the measurable properties that the system
         * requirements constrain. The design in PH03 gives them values.
         */

        // External interfaces
        port carrierApi : CarrierApi;
        port recipientApi : RecipientApi;
        port touchPanel : TouchPanelPort;
        port messaging : NotificationPort;

        // Measurable properties (constrained in PH02)
        attribute doorOpenLatency :> ISQ::duration;
        attribute notificationDelay :> ISQ::duration;
        attribute codeValidity :> ISQ::duration;
        attribute offlineAutonomy :> ISQ::duration;
        attribute apiAvailability : Real;
        attribute codesStoredInClear : Boolean;
    }

    // ==================================================================
    // Actors and external systems
    // ==================================================================
    part def Recipient {
        doc /* A person who collects a parcel from a locker. */
        port panel : ~TouchPanelPort;
        port app : ~RecipientApi;
    }

    part def Courier {
        doc /* A delivery driver who puts parcels into lockers. */
        port panel : ~TouchPanelPort;
    }

    part def Operator {
        doc /* ParcelHub staff who monitor the locker network and fix faults. */
    }

    part def CarrierSystem {
        doc /* The IT system of a courier company that books compartments. */
        port bookingClient : ~CarrierApi;
    }

    part def MessagingGateway {
        doc /* An external provider that delivers SMS and push notifications. */
        port inbound : ~NotificationPort;
    }

    // ==================================================================
    // Use cases
    // ==================================================================
    use case def BookCompartment {
        doc /* A carrier system reserves a compartment before delivery. */
        subject hub : ParcelHubSystem;
        actor carrier : CarrierSystem;
        objective {
            doc /* A compartment of the right size is reserved for the parcel. */
        }
    }

    use case def DeliverParcel {
        doc /* A courier puts a booked parcel into its compartment. */
        subject hub : ParcelHubSystem;
        actor courier : Courier;
        actor gateway : MessagingGateway;
        objective {
            doc /* The parcel is locked in and the recipient has a pickup code. */
        }

        action authenticateCourier;
        action openReservedCompartment;
        action placeParcel;
        action closeDoor;
        action notifyRecipient;

        first start then authenticateCourier;
        first authenticateCourier then openReservedCompartment;
        first openReservedCompartment then placeParcel;
        first placeParcel then closeDoor;
        first closeDoor then notifyRecipient;
        first notifyRecipient then done;
    }

    use case def AuthenticateRecipient {
        doc /* The recipient proves the right to a parcel with a pickup code or QR code. */
        subject hub : ParcelHubSystem;
        actor recipient : Recipient;
    }

    use case def CollectParcel {
        doc /* A recipient takes a parcel out of a locker. */
        subject hub : ParcelHubSystem;
        actor recipient : Recipient;
        objective {
            doc /* The recipient has the parcel and the compartment is free again. */
        }

        include use case authenticate : AuthenticateRecipient;
        action openCompartment;
        action takeParcel;
        action closeDoor;

        first start then authenticate;
        first authenticate then openCompartment;
        first openCompartment then takeParcel;
        first takeParcel then closeDoor;
        first closeDoor then done;
    }

    use case def ReturnExpiredParcel {
        doc /* A courier removes a parcel that nobody collected before the code expired. */
        subject hub : ParcelHubSystem;
        actor courier : Courier;
    }

    use case def MonitorLockerNetwork {
        doc /* An operator watches locker health and takes faulty compartments out of service. */
        subject hub : ParcelHubSystem;
        actor operator : Operator;
    }

    // ==================================================================
    // Context: the system of interest in its environment
    // ==================================================================
    part parcelHubContext {
        doc
        /* The operational context. The interfaces connect the external
         * parties to the boundary ports of the black-box system.
         */
        part parcelHub : ParcelHubSystem;

        part recipients : Recipient [*];
        part couriers : Courier [*];
        part operators : Operator [1..*];
        part carrierSystems : CarrierSystem [1..*];
        part messagingGateway : MessagingGateway [1];

        connect carrierSystems.bookingClient to parcelHub.carrierApi;
        connect recipients.app to parcelHub.recipientApi;
        connect recipients.panel to parcelHub.touchPanel;
        connect couriers.panel to parcelHub.touchPanel;
        connect parcelHub.messaging to messagingGateway.inbound;
        connect operators to parcelHub;

        use case book : BookCompartment {
            subject :>> hub = parcelHub;
        }
        use case deliver : DeliverParcel {
            subject :>> hub = parcelHub;
        }
        use case collect : CollectParcel {
            subject :>> hub = parcelHub;
        }
        use case returnExpired : ReturnExpiredParcel {
            subject :>> hub = parcelHub;
        }
        use case monitor : MonitorLockerNetwork {
            subject :>> hub = parcelHub;
        }
    }
}
