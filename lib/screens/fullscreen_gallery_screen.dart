import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Full-screen gallery, OLX style.
///
/// Tap a photo/video on Ad Detail to open this.
/// Swipe left / right through video (slide 1) then photos.
/// Photos: pinch to zoom in / out, drag to move, double-tap
/// to zoom in / out. Video: tap to play / pause.
class FullscreenGalleryScreen extends StatefulWidget {
  final List<String> images;
  final String videoUrl;
  final int initialIndex;

  const FullscreenGalleryScreen({
    super.key,
    required this.images,
    required this.videoUrl,
    this.initialIndex = 0,
  });

  @override
  State<FullscreenGalleryScreen> createState() =>
      _FullscreenGalleryScreenState();
}

class _FullscreenGalleryScreenState extends State<FullscreenGalleryScreen> {
  late final PageController _controller;
  late int _index;
  VideoPlayerController? _videoController;
  bool _videoReady = false;
  final TransformationController _zoomController =
      TransformationController();

  bool get _hasVideo => widget.videoUrl.isNotEmpty;
  int get _slideCount =>
      widget.images.length + (_hasVideo ? 1 : 0);

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: _index);
    if (_hasVideo) {
      final VideoPlayerController controller =
          VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );
      _videoController = controller;
      controller.initialize().then((_) {
        if (mounted) {
          setState(() {
            _videoReady = true;
          });
        }
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _videoController?.dispose();
    _zoomController.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_zoomController.value == Matrix4.identity()) {
      _zoomController.value = Matrix4.identity()..scale(2.0);
    } else {
      _zoomController.value = Matrix4.identity();
    }
  }

  String _label() {
    if (_hasVideo) {
      if (_index == 0) {
        return 'Video 1 of $_slideCount';
      }
      return 'Photo $_index of ${widget.images.length}';
    }
    return 'Photo ${_index + 1} of ${widget.images.length}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(_label()),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: _slideCount,
        onPageChanged: (int index) {
          setState(() {
            _index = index;
            _zoomController.value = Matrix4.identity();
            if (_videoController != null && index != 0) {
              _videoController!.pause();
            }
          });
        },
        itemBuilder: (BuildContext context, int index) {
          if (_hasVideo && index == 0) {
            return Container(
              color: Colors.black,
              child: _videoReady
                  ? Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox.expand(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width:
                                  _videoController!.value.size.width,
                              height:
                                  _videoController!.value.size.height,
                              child: VideoPlayer(_videoController!),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              if (_videoController!.value.isPlaying) {
                                _videoController!.pause();
                              } else {
                                _videoController!.play();
                              }
                            });
                          },
                          child: Container(
                            color: Colors.transparent,
                            child: Icon(
                              _videoController!.value.isPlaying
                                  ? Icons.pause_circle_filled
                                  : Icons.play_circle_filled,
                              size: 72,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    )
                  : const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white,
                      ),
                    ),
            );
          }
          final int photoIndex = _hasVideo ? index - 1 : index;
          return GestureDetector(
            onDoubleTap: _toggleZoom,
            child: InteractiveViewer(
              transformationController: _zoomController,
              minScale: 1.0,
              maxScale: 4.0,
              child: Center(
                child: Image.network(
                  widget.images[photoIndex],
                  fit: BoxFit.contain,
                  loadingBuilder: (
                    BuildContext context,
                    Widget child,
                    ImageChunkEvent? loadingProgress,
                  ) {
                    if (loadingProgress == null) {
                      return child;
                    }
                    return const CircularProgressIndicator(
                      color: Colors.white,
                    );
                  },
                  errorBuilder: (
                    BuildContext context,
                    Object error,
                    StackTrace? stackTrace,
                  ) {
                    return const Text(
                      'PHOTO',
                      style: TextStyle(color: Colors.white),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}