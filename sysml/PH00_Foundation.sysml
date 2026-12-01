package ParcelHubFoundation {
    doc
    /* Shared building blocks for the ParcelHub case study.
     * Every other ParcelHub package imports this package.
     * It holds the base definitions for software components and execution
     * platforms, and the metadata that classifies them.
     */

    private import ScalarValues::*;

    // ------------------------------------------------------------------
    // Classification metadata
    // ------------------------------------------------------------------

    enum def ComponentKind {
        enum firmware;
        enum service;
        enum gateway;
        enum mobileApp;
        enum webApp;
        enum dataStore;
    }

    enum def ProtocolKind {
        enum https;
        enum mqtt;
        enum ble;
        enum eventBus;
        enum inProcess;
        enum gpio;
    }

    metadata def SoftwareComponent {
        doc
        /* Marks a part definition as a deployable software component.
         * Scripts read this metadata to build component catalogues.
         */
        attribute kind : ComponentKind;
        attribute technology : String;
        attribute owningTeam : String;
    }

    metadata def Protocol {
        doc
        /* Records the transport protocol that realises an interface. */
        attribute kind : ProtocolKind;
        attribute version : String;
    }

    // ------------------------------------------------------------------
    // Base definitions
    // ------------------------------------------------------------------

    abstract part def Component {
        doc
        /* Base definition for every logical software component.
         * The timing attribute feeds the latency analysis in PH07.
         */
        attribute processingTime :> ISQ::duration default 0 [SI::s];
        attribute memoryFootprintMiB : Integer default 0;
    }

    abstract part def ExecutionPlatform {
        doc
        /* Base definition for hardware or infrastructure that runs software. */
        attribute ramMiB : Integer;
        attribute cpuCores : Integer;
    }
}
