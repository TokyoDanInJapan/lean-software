package ParcelHubDeployment {
    doc
    /* Deployment view of ParcelHub (module S7).
     * Platforms:  the hardware and infrastructure that run the software.
     * Allocation: which logical component runs on which platform.
     * Variants:   deployment options and two concrete configurations.
     */

    private import ScalarValues::*;
    private import ParcelHubFoundation::*;
    private import ParcelHubLogicalArchitecture::*;

    // ==================================================================
    // Execution platforms
    // ==================================================================
    package Platforms {
        part def EmbeddedBoard specializes ExecutionPlatform {
            doc /* ARM single-board computer inside the locker. */
            attribute :>> ramMiB = 512;
            attribute :>> cpuCores = 4;
        }

        abstract part def NetworkConnection {
            doc
            /* Any network connection of a locker unit. LockerUnit types its
             * connection with this abstract definition, so that a later design
             * can add a new kind of connection without changing LockerUnit.
             */
        }

        part def LteModem specializes NetworkConnection {
            doc /* Cellular connection for lockers without a wired network. */
        }

        part def EthernetAdapter specializes NetworkConnection {
            doc /* Wired connection for lockers inside buildings. */
        }

        variation part def Connectivity specializes NetworkConnection {
            doc /* Each locker unit has exactly one kind of network connection. */
            variant part lte : LteModem;
            variant part ethernet : EthernetAdapter;
        }

        part def LockerUnit {
            doc /* One physical locker: a board, a touchscreen, doors and a network connection. */
            part computeBoard : EmbeddedBoard;
            part touchScreen;
            part doorLocks [12..60];
            part connectivity : NetworkConnection;
        }

        part def ComputeNode specializes ExecutionPlatform {
            attribute :>> ramMiB = 16384;
            attribute :>> cpuCores = 8;
        }

        part def KubernetesCluster specializes ExecutionPlatform {
            doc /* A container platform with at least three nodes for redundancy. */
            part nodes : ComputeNode [3..*];
        }

        part def ManagedDatabase specializes ExecutionPlatform {
            doc /* A managed PostgreSQL service with a standby replica. */
        }

        part def OnPremisesServer specializes ExecutionPlatform {
            doc /* A single server in the customer data centre. */
            attribute :>> ramMiB = 65536;
            attribute :>> cpuCores = 32;
        }

        variation part def CloudHosting specializes ExecutionPlatform {
            doc /* The back end runs in a public cloud or on the customer premises. */
            variant part publicCloud : KubernetesCluster;
            variant part onPremises : OnPremisesServer;
        }
    }

    // ==================================================================
    // Allocation of software to platforms
    // ==================================================================
    allocation def SoftwareDeployment {
        doc /* Allocates a logical software component to the platform that runs it. */
        end part software : Component;
        end part platform : ExecutionPlatform;
    }

    abstract part deploymentFamily {
        doc
        /* The common deployment structure. Each configuration below selects
         * one variant for hosting and for locker connectivity.
         */
        private import Platforms::*;

        part logical : ParcelHubPlatform;

        part lockerUnits : LockerUnit [1..*];
        part hosting : CloudHosting;
        part database : ManagedDatabase;

        allocation firmwareOnBoard : SoftwareDeployment
            allocate logical.locker to lockerUnits.computeBoard;
        allocation gatewayOnHosting : SoftwareDeployment
            allocate logical.cloud.gateway to hosting;
        allocation bookingsOnHosting : SoftwareDeployment
            allocate logical.cloud.bookings to hosting;
        allocation accessCodesOnHosting : SoftwareDeployment
            allocate logical.cloud.accessCodes to hosting;
        allocation notificationsOnHosting : SoftwareDeployment
            allocate logical.cloud.notifications to hosting;
        allocation fleetOnHosting : SoftwareDeployment
            allocate logical.cloud.fleet to hosting;
        allocation portalOnHosting : SoftwareDeployment
            allocate logical.operatorPortal to hosting;
        allocation dataOnDatabase : SoftwareDeployment
            allocate logical.cloud.database to database;

        // Resource check: the firmware must leave half of the 512 MiB board memory free
        assert constraint memoryHeadroom {
            logical.locker.memoryFootprintMiB <= 256
        }
    }

    // ==================================================================
    // Concrete configurations
    // ==================================================================
    part cityNetwork :> deploymentFamily {
        doc /* Public lockers in a city: public cloud hosting and LTE connections. */
        part redefines hosting = hosting::publicCloud;
        part redefines lockerUnits {
            part redefines connectivity : Platforms::Connectivity = Platforms::Connectivity::lte;
        }
    }

    part campusNetwork :> deploymentFamily {
        doc /* Lockers inside one company campus: on-premises hosting and wired connections. */
        part redefines hosting = hosting::onPremises;
        part redefines lockerUnits {
            part redefines connectivity : Platforms::Connectivity = Platforms::Connectivity::ethernet;
        }
    }
}
