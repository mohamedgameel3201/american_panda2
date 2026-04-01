import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:webinar/common/utils/date_formater.dart';
import 'package:webinar/common/utils/download_manager.dart';
import 'package:webinar/config/assets.dart';
import 'package:webinar/config/colors.dart';
import 'package:webinar/config/styles.dart';

import '../../../../../common/common.dart';

class CourseVideoPlayer extends StatefulWidget {
  final String url;
  final String imageCover;
  final bool isLoadNetwork;
  final String? localFileName;
  final RouteObserver<ModalRoute<void>> routeObserver;

  const CourseVideoPlayer(
    this.url,
    this.imageCover,
    this.routeObserver, {
    this.isLoadNetwork = true,
    this.localFileName,
    super.key,
  });

  @override
  State<CourseVideoPlayer> createState() => _CourseVideoPlayerState();
}

class _CourseVideoPlayerState extends State<CourseVideoPlayer> with RouteAware {
  VideoPlayerController? controller;

  bool isPlaying = false;
  bool isMuted = false;

  Duration videoDuration = Duration.zero;
  Duration videoPosition = Duration.zero;

  @override
  void initState() {
    super.initState();
    initVideo();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      widget.routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    widget.routeObserver.unsubscribe(this);
    controller?.removeListener(_videoListener);
    controller?.dispose();
    super.dispose();
  }

  @override
  void didPush() {}

  @override
  void didPushNext() {
    controller?.pause();
  }

  @override
  void didPopNext() {
    controller?.play();
  }

  Future<void> initVideo() async {
    try {
      if (widget.isLoadNetwork) {
        controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      } else {
        final directory = (await getApplicationSupportDirectory()).path;
        final filePath = '$directory/${widget.localFileName}';

        final isExistFile = await DownloadManager.findFile(
          directory,
          widget.localFileName!,
          isOpen: false,
        );

        if (!isExistFile) return;

        controller = VideoPlayerController.file(File(filePath));
      }

      await controller!.initialize();
      controller!.addListener(_videoListener);
      await controller!.play();

      setState(() {
        isPlaying = controller!.value.isPlaying;
        videoDuration = controller!.value.duration;
        videoPosition = controller!.value.position;
      });
    } catch (e) {
      debugPrint('Video init error: $e');
    }
  }

  void _videoListener() {
    final c = controller;
    if (c == null || !mounted) return;

    setState(() {
      isPlaying = c.value.isPlaying;
      videoDuration = c.value.duration;
      videoPosition = c.value.position;
      isMuted = c.value.volume == 0;
    });
  }

  void _togglePlayPause() {
    final c = controller;
    if (c == null) return;

    if (c.value.isPlaying) {
      c.pause();
    } else {
      c.play();
    }
  }

  void _toggleMute() {
    final c = controller;
    if (c == null) return;

    if (c.value.volume == 0) {
      c.setVolume(1.0);
    } else {
      c.setVolume(0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final isReady = c != null && c.value.isInitialized;

    return Column(
      children: [
        ClipRRect(
          borderRadius: borderRadius(),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: isReady ? c.value.aspectRatio : (16 / 9),
                child: isReady
                    ? VideoPlayer(c)
                    : Container(
                        color: Colors.black12,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(),
                      ),
              ),
            ],
          ),
        ),
        space(12),
        AnimatedCrossFade(
          firstChild: Container(
            padding: padding(horizontal: 16, vertical: 16),
            width: getSize().width,
            decoration: BoxDecoration(
              color: whiteFF_26,
              borderRadius: borderRadius(),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _togglePlayPause,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: greyB2,
                          ),
                        ),
                        child: Icon(
                          !isPlaying
                              ? Icons.play_arrow_rounded
                              : Icons.pause,
                          size: 17,
                          color: greyB2,
                        ),
                      ),
                    ),
                    space(0, width: 16),
                    Text(
                      '${secondDurationToString(videoPosition.inSeconds)} / ${secondDurationToString(videoDuration.inSeconds)}',
                      style: style12Regular().copyWith(color: greyB2),
                    ),
                  ],
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _toggleMute,
                      behavior: HitTestBehavior.opaque,
                      child: SvgPicture.asset(
                        isMuted
                            ? AppAssets.soundOffSvg
                            : AppAssets.soundOnSvg,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          secondChild: SizedBox(width: getSize().width),
          crossFadeState: CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 300),
        ),
      ],
    );
  }
}