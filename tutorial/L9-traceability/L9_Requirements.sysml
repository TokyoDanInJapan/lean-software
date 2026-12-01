package ParcelHubLeanL9 {
    doc /* Two requirements for the exercise of module L9. */
    private import ParcelHubContext::*;

    requirement def <'SWR-12'> FreeCountBound {
        doc /* The free count of a locker shall not exceed its number of compartments. */
        subject hub : ParcelHubSystem;
    }

    requirement def <'SWR-13'> FullLocker {
        doc /* A locker whose compartments are all booked shall show no free compartment. */
        subject hub : ParcelHubSystem;
    }
}
