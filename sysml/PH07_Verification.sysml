package ParcelHubVerification {
    doc
    /* Verification view of ParcelHub (module S8).
     * SoftwareRequirements: requirements allocated to software components.
     * Satisfaction:         claims that the design meets the requirements.
     * TestCases:            verification definitions that prove the claims by test.
     * TestCampaign:         the planned test runs for one release.
     */

    private import ScalarValues::*;
    private import VerificationCases::*;
    private import ParcelHubRequirements::Templates::*;
    private import ParcelHubRequirements::SystemRequirements::*;
    private import ParcelHubLogicalArchitecture::*;
    private import ParcelHubLogicalArchitecture::LockerSoftware::*;
    private import ParcelHubLogicalArchitecture::CloudServices::*;

    // ==================================================================
    // Software requirements (derived from system requirements)
    // ==================================================================
    package SoftwareRequirements {
        requirement def <'SWR-01'> LocalCodeRetention specializes MinimumDuration {
            doc /* The code cache shall keep each code hash for at least 24 hours after its last sync. */
            subject cache : CodeCache;
            attribute :>> measured = cache.retention;
            attribute :>> limit = 24 [SI::h];
        }

        requirement def <'SWR-02'> UnlockPathBudget specializes MaximumDuration {
            doc /* The locker firmware shall unlock a door within 1.5 seconds of a valid code, leaving a margin on SR-04. */
            subject firmware : LockerFirmware;
            attribute :>> measured = firmware.unlockLatency;
            attribute :>> limit = 1.5 [SI::s];
        }

        requirement def <'SWR-03'> HashedCodeStorage {
            doc /* The access code service shall store only salted hashes of pickup codes. */
            subject service : AccessCodeService;
            require constraint {
                service.storesHashesOnly
            }
        }

        // SWR-02 refines the system latency requirement SR-04
        dependency swr02FromSr04 from UnlockPathBudget to DoorOpenLatency;
        dependency swr01FromSr05 from LocalCodeRetention to OfflineOperation;
        dependency swr03FromSr07 from HashedCodeStorage to NoClearTextCodes;
    }

    // ==================================================================
    // Satisfaction claims (checked against the design values in module S8)
    // ==================================================================
    package Satisfaction {
        private import SoftwareRequirements::*;

        part parcelHubDesign : ParcelHubPlatform {
            doc /* The ParcelHub design claims to satisfy all system requirements. */
            satisfy requirement : SystemRequirementSpecification;
        }

        part lockerFirmwareDesign : LockerFirmware {
            satisfy requirement : UnlockPathBudget;
        }

        part codeCacheDesign : CodeCache {
            satisfy requirement : LocalCodeRetention;
        }

        part accessCodeServiceDesign : AccessCodeService {
            satisfy requirement : HashedCodeStorage;
        }
    }

    // ==================================================================
    // Test cases
    // ==================================================================
    package TestCases {

        verification def <'TC-01'> CollectionTest {
            doc
            /* Deposit parcels in five compartments. Enter each pickup code, and check
             * that only its own compartment opens.
             */
            subject hub : ParcelHubPlatform;
            objective {
                verify requirement collect : CollectWithCode;
            }

            attribute correctDoors : Integer;
            attribute wrongDoors : Integer;

            first start;
            then action depositParcels;
            then action enterCodes;
            then done;

            return verdict : VerdictKind =
                if correctDoors == 5 and wrongDoors == 0 ? VerdictKind::pass else VerdictKind::fail;
        }

        verification def <'TC-04'> DoorOpenLatencyTest {
            doc
            /* Hardware-in-the-loop test on a locker unit. Enter 100 valid codes
             * and measure the time from the last key press to the lock release.
             */
            subject locker : LockerFirmware;
            objective latencyObjective {
                // SWR-02 has the firmware as its subject. It refines SR-04.
                verify requirement budget : SoftwareRequirements::UnlockPathBudget;
            }

            attribute worstMeasuredLatency :> ISQ::duration;

            first start;
            then action provisionTestCodes;
            then action enterCodesAndMeasure;
            then action collectLogs;
            then done;

            return verdict : VerdictKind =
                if worstMeasuredLatency <= latencyObjective.budget.limit ? VerdictKind::pass else VerdictKind::fail;
        }

        verification def <'TC-05'> OfflineCollectionTest {
            doc
            /* Disconnect the locker from the network for 24 hours, then
             * collect three parcels with codes issued before the disconnection.
             */
            subject hub : ParcelHubPlatform;
            objective {
                verify requirement offline : OfflineOperation;
            }

            attribute parcelsCollected : Integer;

            first start;
            then action issueCodesWhileOnline;
            then action disconnectNetwork;
            then action waitTwentyFourHours;
            then action collectParcels;
            then action reconnectAndCheckSync;
            then done;

            return verdict : VerdictKind =
                if parcelsCollected == 3 ? VerdictKind::pass else VerdictKind::fail;
        }

        verification def <'TC-07'> CodeStorageInspection {
            doc /* Review the database schema and a production snapshot for clear-text codes, and check that each hash has a salt of its own. */
            subject service : AccessCodeService;
            objective {
                verify requirement hashedStorage : SoftwareRequirements::HashedCodeStorage;
            }
        }
    }

    // ==================================================================
    // Test campaign for one release
    // ==================================================================
    part releaseTestCampaign {
        doc /* The verification runs planned for ParcelHub release 1.0. */
        private import TestCases::*;

        part systemUnderTest : ParcelHubPlatform;

        verification doorLatencyRun : DoorOpenLatencyTest {
            subject :>> locker = systemUnderTest.locker;
        }
        verification collectionRun : CollectionTest {
            subject :>> hub = systemUnderTest;
        }
        verification offlineRun : OfflineCollectionTest {
            subject :>> hub = systemUnderTest;
        }
        verification storageInspection : CodeStorageInspection {
            subject :>> service = systemUnderTest.cloud.accessCodes;
        }
    }
}
