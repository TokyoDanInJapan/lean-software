package ParcelHubBehaviour {
    doc
    /* Behaviour view of ParcelHub (module S6).
     * Workflows (action definitions) describe what a component does step by step.
     * Lifecycles (state definitions) describe how an object reacts to events over time.
     * The components in PH03 perform the workflows and exhibit the lifecycles.
     */

    private import ScalarValues::*;
    private import ParcelHubInterfaces::Messages::*;

    // ==================================================================
    // Internal events (signals that trigger state transitions)
    // ==================================================================
    item def CourierAuthenticated;
    item def CodeAccepted;
    item def DoorClosed;
    item def CodeExpired;
    item def ReturnCompleted;
    item def FaultDetected;
    item def MaintenanceRequested;
    item def MaintenanceCompleted;
    item def SelfTestPassed;
    item def ConnectionLost;
    item def ConnectionRestored;
    item def ParcelAnnounced;
    item def ParcelDeposited;
    item def ParcelCollected;
    item def ParcelReturned;

    // ==================================================================
    // Workflows (actions)
    // ==================================================================
    action def ValidateCode {
        doc /* Check an entered code against the local cache of code hashes. */
        in item code : CodeEntered;
        out attribute isValid : Boolean;
        out attribute compartmentNumber : Integer;

        first start;
        then action hashCode;
        then action lookUpHash;
        then action checkExpiry;
        then done;
    }

    action def UnlockCompartment {
        in attribute compartmentNumber : Integer;
    }

    action def ShowMessage {
        in attribute text : String;
    }

    action def ReportEvent {
        doc /* Queue an event for the cloud. The connector sends it when the link is up. */
    }

    action def CollectParcelFlow {
        doc
        /* Locker-side workflow for the CollectParcel use case.
         * Every step runs on the locker, so collection also works offline (SR-05).
         */
        in item entered : CodeEntered;

        first start;
        then action validate : ValidateCode {
            in item :>> code = entered;
        }
        then if validate.isValid {
            action unlock : UnlockCompartment {
                in attribute :>> compartmentNumber = validate.compartmentNumber;
            }
            then action waitForDoorClosed;
            then action reportCollection : ReportEvent;
        } else {
            action reject : ShowMessage {
                in attribute :>> text = "Code not recognised. Please try again.";
            }
        }
        then done;
    }

    action def DepositParcelFlow {
        doc
        /* Locker-side workflow for the DeliverParcel use case.
         * After the door closes, the locker reports the deposit and updates
         * the screen at the same time (fork and join).
         */
        first start;
        then action authenticateCourier;
        then action unlockReserved : UnlockCompartment;
        then action waitForDoorClosed;
        then fork;
            then reportDeposit;
            then confirmOnScreen;

        action reportDeposit : ReportEvent;
            then finished;
        action confirmOnScreen : ShowMessage {
            in attribute :>> text = "Parcel stored. Thank you.";
        }
            then finished;

        join finished;
        then done;
    }

    // ==================================================================
    // Lifecycles (state machines)
    // ==================================================================
    state def CompartmentLifecycle {
        doc
        /* Lifecycle of one locker compartment.
         *
         * | From           | Event                | To             |
         * |----------------|----------------------|----------------|
         * | available      | BookingConfirmed     | reserved       |
         * | available      | FaultDetected        | outOfService   |
         * | reserved       | CourierAuthenticated | depositing     |
         * | reserved       | after 24 h           | available      |
         * | depositing     | DoorClosed           | occupied       |
         * | occupied       | CodeAccepted         | collecting     |
         * | occupied       | CodeExpired          | awaitingReturn |
         * | collecting     | DoorClosed           | available      |
         * | awaitingReturn | ReturnCompleted      | available      |
         * | outOfService   | MaintenanceCompleted | available      |
         */

        attribute compartmentNumber : Integer;
        ref port doorControl;
        ref port cloudLink;

        first start
            then available;

        state available;
            accept BookingConfirmed via cloudLink
                then reserved;
            accept FaultDetected
                then outOfService;

        state reserved;
            accept CourierAuthenticated
                do send new UnlockCommand(compartmentNumber) via doorControl
                then depositing;
            accept after 24 [SI::h]
                then available;

        state depositing;
            accept DoorClosed
                then occupied;

        state occupied;
            accept CodeAccepted
                do send new UnlockCommand(compartmentNumber) via doorControl
                then collecting;
            accept CodeExpired
                then awaitingReturn;

        state collecting;
            accept DoorClosed
                then available;

        state awaitingReturn;
            accept ReturnCompleted
                then available;

        state outOfService {
            entry action reportFault : ReportEvent;
        }
            accept MaintenanceCompleted
                then available;
    }

    state def LockerOperatingMode {
        doc
        /* Operating mode of a whole locker unit.
         * Connectivity and service mode change independently, so they are
         * parallel regions of the running state.
         */

        ref port cloudLink;
        attribute lockerId : String;

        first start
            then booting;

        state booting;
            accept SelfTestPassed
                then running;

        state running parallel {
            state connectivity {
                first start
                    then online;

                state online;
                    accept ConnectionLost
                        then offline;

                state offline {
                    doc /* Codes are checked against the local cache and events are buffered. */
                    do action serveFromCache;
                    exit send new SyncRequest(lockerId) via cloudLink;
                }
                    accept ConnectionRestored
                        then online;
            }

            state service {
                first start
                    then normal;

                state normal;
                    accept MaintenanceRequested
                        then maintenance;

                state maintenance;
                    accept MaintenanceCompleted
                        then normal;
            }
        }
    }

    state def ParcelLifecycle {
        doc
        /* Lifecycle of a parcel booking, owned by the BookingService in the cloud.
         * The component that exhibits the lifecycle binds codeValidity, so that
         * SR-02 and the timeout use the same value.
         */

        attribute codeValidity :> ISQ::duration;

        first start
            then announced;

        state announced;
            accept ParcelDeposited
                then inLocker;

        state inLocker;
            accept ParcelCollected
                then collected;
            accept after codeValidity
                then expired;

        // A locker that was offline can report a collection after the cloud has
        // expired the parcel. The locker checked the code, so the collection counts.
        state expired;
            accept ParcelReturned
                then returned;
            accept ParcelCollected
                then collected;

        state collected;
            then done;
        state returned;
            then done;
    }
}
