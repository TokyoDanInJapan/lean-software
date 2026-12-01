package ParcelHubRequirements {
    doc
    /* Requirements view of ParcelHub (module S3).
     * Templates:          reusable requirement patterns with formal constraints.
     * StakeholderNeeds:   what users and the business need, in their words.
     * SystemRequirements: what the black-box system shall do, with measurable limits.
     * Derivation:         trace links from system requirements to stakeholder needs.
     */

    private import ScalarValues::*;
    private import ParcelHubContext::*;

    // ==================================================================
    // Reusable requirement templates
    // ==================================================================
    package Templates {
        requirement def MaximumDuration {
            doc /* The value of {measured} must not be more than {limit}. */
            attribute measured :> ISQ::duration;
            attribute limit :> ISQ::duration;
            require constraint {
                measured <= limit
            }
        }

        requirement def MinimumDuration {
            doc /* The value of {measured} must be at least {limit}. */
            attribute measured :> ISQ::duration;
            attribute limit :> ISQ::duration;
            require constraint {
                measured >= limit
            }
        }

        requirement def MinimumRatio {
            doc /* The value of {measured} must be at least {limit}. Both are ratios from 0 to 1. */
            attribute measured : Real;
            attribute limit : Real;
            assume constraint {
                limit >= 0 and limit <= 1
            }
            require constraint {
                measured >= limit
            }
        }
    }

    // ==================================================================
    // Stakeholder needs
    // ==================================================================
    package StakeholderNeeds {
        requirement def <'SN-01'> QuickCollection {
            doc /* Recipients want to collect a parcel in less than one minute, at any time of day. */
            subject hub : ParcelHubSystem;
            stakeholder recipient : Recipient;
        }

        requirement def <'SN-02'> TimelyInformation {
            doc /* Recipients want to know as soon as their parcel is in a locker. */
            subject hub : ParcelHubSystem;
            stakeholder recipient : Recipient;
        }

        requirement def <'SN-03'> DependableService {
            doc /* Carriers want to book compartments at any time, and lockers must work when the network is down. */
            subject hub : ParcelHubSystem;
            stakeholder carrier : CarrierSystem;
        }

        requirement def <'SN-04'> ParcelSecurity {
            doc /* Only the intended recipient can open the compartment that holds a parcel. */
            subject hub : ParcelHubSystem;
            stakeholder recipient : Recipient;
        }
    }

    // ==================================================================
    // System requirements (black box)
    // ==================================================================
    package SystemRequirements {
        private import Templates::*;

        requirement def <'SR-01'> CollectWithCode {
            doc /* The system shall open the correct compartment when a recipient enters a valid pickup code. */
            subject hub : ParcelHubSystem;
            require constraint {
                language "English"
                /* A valid code opens only the compartment that holds the parcel for that code. */
            }
        }

        requirement def <'SR-02'> CodeValidityPeriod specializes MaximumDuration {
            doc /* A pickup code shall expire no later than 72 hours after the parcel is deposited. */
            subject hub : ParcelHubSystem;
            attribute :>> measured = hub.codeValidity;
            attribute :>> limit = 72 [SI::h];
        }

        requirement def <'SR-03'> NotificationDelay specializes MaximumDuration {
            doc /* The system shall notify the recipient within 60 seconds after the courier closes the door, if the locker is online. */
            subject hub : ParcelHubSystem;
            attribute :>> measured = hub.notificationDelay;
            attribute :>> limit = 60 [SI::s];
        }

        requirement def <'SR-04'> DoorOpenLatency specializes MaximumDuration {
            doc /* The system shall unlock the compartment within 2 seconds after a valid code is entered. */
            subject hub : ParcelHubSystem;
            attribute :>> measured = hub.doorOpenLatency;
            attribute :>> limit = 2 [SI::s];
        }

        requirement def <'SR-05'> OfflineOperation specializes MinimumDuration {
            doc /* A locker shall accept valid pickup codes for at least 24 hours without a cloud connection. */
            subject hub : ParcelHubSystem;
            attribute :>> measured = hub.offlineAutonomy;
            attribute :>> limit = 24 [SI::h];
        }

        requirement def <'SR-06'> ApiAvailability specializes MinimumRatio {
            doc /* The carrier and recipient APIs shall be available at least 99.5 percent of each month. */
            subject hub : ParcelHubSystem;
            attribute :>> measured = hub.apiAvailability;
            attribute :>> limit = 0.995;
        }

        requirement def <'SR-07'> NoClearTextCodes {
            doc /* The system shall not store pickup codes in clear text. */
            subject hub : ParcelHubSystem;
            require constraint {
                not hub.codesStoredInClear
            }
        }

        requirement def <'SRS'> SystemRequirementSpecification {
            doc /* All system requirements for ParcelHub. */
            subject hub : ParcelHubSystem;

            // The subject of each nested requirement binds to the parent subject by default.
            requirement : CollectWithCode;
            requirement : CodeValidityPeriod;
            requirement : NotificationDelay;
            requirement : DoorOpenLatency;
            requirement : OfflineOperation;
            requirement : ApiAvailability;
            requirement : NoClearTextCodes;
        }
    }

    // ==================================================================
    // Trace links: system requirements are derived from stakeholder needs
    // ==================================================================
    package Derivation {
        private import StakeholderNeeds::*;
        private import SystemRequirements::*;

        dependency sr01FromSn01 from CollectWithCode to QuickCollection;
        dependency sr04FromSn01 from DoorOpenLatency to QuickCollection;
        dependency sr03FromSn02 from NotificationDelay to TimelyInformation;
        dependency sr05FromSn03 from OfflineOperation to DependableService;
        dependency sr06FromSn03 from ApiAvailability to DependableService;
        dependency sr02FromSn04 from CodeValidityPeriod to ParcelSecurity;
        dependency sr07FromSn04 from NoClearTextCodes to ParcelSecurity;
    }
}
