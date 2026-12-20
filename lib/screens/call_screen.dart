import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import '../core/constants.dart';
import '../models/app_user.dart';
import '../widgets/state_views.dart';

/// In-app audio / video call (1:1 or group) powered by ZEGOCLOUD.
/// All participants join the same room: the Firestore call document id.
class CallScreen extends StatelessWidget {
  final String callId;
  final bool isVideo;
  final bool isGroup;
  final AppUser me;

  const CallScreen({
    super.key,
    required this.callId,
    required this.isVideo,
    required this.isGroup,
    required this.me,
  });

  @override
  Widget build(BuildContext context) {
    if (AppConfig.zegoAppId == 0 || AppConfig.zegoAppSign.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.key_rounded,
          title: 'Calling is not configured',
          subtitle: 'Add ZEGO_APP_ID and ZEGO_APP_SIGN in lib/core/constants.dart.',
        ),
      );
    }
    final config = isVideo
        ? (isGroup
            ? ZegoUIKitPrebuiltCallConfig.groupVideoCall()
            : ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall())
        : (isGroup
            ? ZegoUIKitPrebuiltCallConfig.groupVoiceCall()
            : ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall());
    return Scaffold(
      body: ZegoUIKitPrebuiltCall(
        appID: AppConfig.zegoAppId,
        appSign: AppConfig.zegoAppSign,
        userID: me.uid,
        userName: me.name,
        callID: callId,
        config: config,
      ),
    );
  }
}
