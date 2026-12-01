package ParcelHubLeanFindings {
    doc
    /* Requirements that the Lean proofs of this tutorial need, and that the ParcelHub
     * model did not state. Each one is a premise or a correction that a proof found.
     */

    private import ScalarValues::*;
    private import ParcelHubContext::*;
    private import ParcelHubRequirements::Templates::*;
    private import ParcelHubRequirements::SystemRequirements::*;
    private import ParcelHubRequirements::StakeholderNeeds::*;
    private import ParcelHubLogicalArchitecture::LockerSoftware::*;

    requirement def <'HWR-01'> HardwareDelay specializes MaximumDuration {
        doc /* The locker hardware shall add no more than 0.5 seconds to the unlock path (module L3). */
        subject firmware : LockerFirmware;
        attribute :>> limit = 0.5 [SI::s];
    }

    requirement def <'HWR-02'> TruthfulSensor {
        doc /* The parcel sensor shall report whether a parcel is in the compartment when the door closes (module L4). */
        subject firmware : LockerFirmware;
    }

    requirement def <'SWR-05'> UniqueHashes {
        doc /* The code cache shall refuse a code whose hash it already holds (module L5). */
        subject cache : CodeCache;
    }

    requirement def <'SWR-06'> ClockMargin {
        doc /* The validity of a code plus the largest drift of the locker clock shall not exceed 72 hours (module L5). */
        subject hub : ParcelHubSystem;
    }

    requirement def <'SWR-07'> SensedClosing {
        doc /* A compartment shall become available only if the parcel sensor reports that it is empty (module L4). */
        subject manager : CompartmentManager;
    }

    requirement def <'SWR-08'> NumberedReports {
        doc /* The cloud shall apply the reports of a locker in the order of their numbers, each one once (module L7). */
        subject hub : ParcelHubSystem;
    }

    requirement def <'SWR-09'> FaultInEveryState {
        doc /* A fault shall take a compartment out of service in every state (module L4). */
        subject manager : CompartmentManager;
    }

    requirement def <'SWR-10'> AuthorisedUnlock {
        doc /* An unlock command shall be sent only for an authenticated courier or an accepted code (module L4). */
        subject manager : CompartmentManager;
    }

    requirement def <'SWR-11'> DeliveredCodes {
        doc /* A code shall reach the locker before the recipient is told of it (module L5). */
        subject hub : ParcelHubSystem;
    }

    dependency hwr01FromSr04 from HardwareDelay to DoorOpenLatency;
    dependency hwr02FromSn04 from TruthfulSensor to ParcelSecurity;
    dependency swr05FromSr01 from UniqueHashes to CollectWithCode;
    dependency swr06FromSr02 from ClockMargin to CodeValidityPeriod;
    dependency swr07FromSn04 from SensedClosing to ParcelSecurity;
    dependency swr08FromSn03 from NumberedReports to DependableService;
    dependency swr10FromSn04 from AuthorisedUnlock to ParcelSecurity;
    dependency swr11FromSr05 from DeliveredCodes to OfflineOperation;
    dependency swr09FromSn03 from FaultInEveryState to DependableService;
}
