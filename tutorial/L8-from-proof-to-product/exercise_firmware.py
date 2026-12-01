"""The compartment firmware, written by another team in another language.

Exercise for module L8. It has three mistakes. Find them with `python tools/check.py L8`.
"""

STATES = ("available", "reserved", "depositing", "occupied", "collecting", "awaitingReturn", "outOfService")


def step(state, event, sensed):
    """The next state. An event that the state does not accept changes nothing."""
    if state == "outOfService":
        if event == "maintenanceCompleted":
            return "available"
        return state
    if event == "faultDetected" and state != "collecting":
        return "outOfService"
    if event == "doorClosed" and state in ("depositing", "collecting"):
        return "occupied" if sensed or state == "depositing" else "available"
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
