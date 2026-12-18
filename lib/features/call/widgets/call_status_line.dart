import 'package:flutter/material.dart';

import '../../../core/utils/date_time_utils.dart';
import '../../../data/models/call_models.dart';
import '../helpers/call_status_text.dart';
import '../../../core/theme/app_palette.dart';

/// Shows the call state ("Calling…") or a live timer ("03:27") once the call is connected.
class CallStatusLine extends StatelessWidget {
  const CallStatusLine({super.key, required this.call});

  final PhoneCall call;

  @override
  Widget build(BuildContext context) {
    final text = CallStatusText.of(call);
    final connectedAt = call.connectedAt;
    if (text != null || connectedAt == null) {
      return Text(text ?? '', style: context.text.callStatus);
    }
    // Ticks once a second; only this small text rebuilds.
    return StreamBuilder<int>(
      stream: Stream<int>.periodic(const Duration(seconds: 1), (i) => i),
      builder: (context, _) =>
          Text(DateTimeUtils.timer(DateTime.now().difference(connectedAt)), style: context.text.callStatus),
    );
  }
}
