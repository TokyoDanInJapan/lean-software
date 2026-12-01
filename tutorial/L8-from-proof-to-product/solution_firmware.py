"""The compartment firmware, written by another team in another language.

This version agrees with the oracle.
"""

STATES = ("available", "reserved", "depositing", "occupied", "collecting", "awaitingReturn", "outOfService")


def step(state, event, sensed):
    """The next state. An event that the state does not accept changes nothing."""
    if state == "outOfService":
        if event == "maintenanceCompleted":
            return "awaitingReturn" if sensed else "available"
        return state
    if event == "faultDetected":
        return "outOfService"
    if event == "doorClosed" and state in ("depositing", "collecting"):
        return "occupied" if sensed else "available"
    if event == "returnCompleted" and state == "awaitingReturn":
        return "awaitingReturn" if sensed else "available"
    table = {
        ("available", "bookingConfirmed"): "reserved",
        ("reserved", "courierAuthenticated"): "depositing",
        ("reserved", "reservationTimeout"): "available",
        ("occupied", "codeAccepted"): "collecting",
        ("occupied", "codeExpired"): "awaitingReturn",
    }
    return table.get((state, event), state)
