package com.visioapps.calloud.bridge

// Names of the message "pipes" between Android and Flutter (must match lib/core/constants/channel_names.dart).
object ChannelNames {
    const val CALLS = "calloud/calls"
    const val DATA = "calloud/data"
    const val SYSTEM = "calloud/system"
    const val CALL_EVENTS = "calloud/call_events"
    const val NAVIGATION_EVENTS = "calloud/navigation_events"
    const val DATA_EVENTS = "calloud/data_events"
}

// Names of the screens Android can ask Flutter to open.
object LaunchRoutes {
    const val EXTRA_ROUTE = "route"
    const val EXTRA_ACTION = "call_action"
    const val EXTRA_FROM_BACKGROUND = "from_background"
    const val ACTION_ANSWER = "answer"
    const val INCOMING_CALL = "incoming_call"
    const val ONGOING_CALL = "ongoing_call"
    const val MISSED_CALLS = "missed_calls"
    const val DIALPAD = "dialpad"
}
