import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../config.dart';

/// Makes a stored media reference loadable: site-relative paths get the
/// server's address. Data URLs and full URLs are returned unchanged.
String? mediaUrl(String? u) {
  if (u == null || u.isEmpty) return null;
  if (u.startsWith('data:') ||
      u.startsWith('http://') ||
      u.startsWith('https://')) {
    return u;
  }
  return '$kApiBase${u.startsWith('/') ? '' : '/'}$u';
}

final _dataCache = <String, Uint8List>{};

Uint8List? _decodeData(String dataUrl) {
  final cached = _dataCache[dataUrl];
  if (cached != null) return cached;
  final comma = dataUrl.indexOf(',');
  if (comma < 0) return null;
  try {
    final bytes = base64Decode(dataUrl.substring(comma + 1));
    if (_dataCache.length > 60) _dataCache.remove(_dataCache.keys.first);
    return _dataCache[dataUrl] = bytes;
  } catch (_) {
    return null;
  }
}

/// Image that works for http(s) URLs, site-relative paths and `data:` URLs
/// (community and review photos are stored as data URLs).
class AnyImage extends StatelessWidget {
  const AnyImage(this.src,
      {super.key,
      this.fit = BoxFit.cover,
      this.width,
      this.height,
      this.radius = 0});
  final String? src;
  final BoxFit fit;
  final double? width, height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = mediaUrl(src);
    final ph = Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined,
          color: Theme.of(context).colorScheme.outline),
    );
    // Decode at the size it is shown, not the full photo: far less memory and
    // much faster scrolling.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final cacheW =
        (((width != null && width!.isFinite) ? width! : screenW) * dpr)
            .round()
            .clamp(120, 1100);
    Widget img;
    if (url == null) {
      img = ph;
    } else if (url.startsWith('data:')) {
      final bytes = _decodeData(url);
      img = bytes == null
          ? ph
          : Image.memory(bytes,
              cacheWidth: cacheW,
              fit: fit,
              width: width,
              height: height,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => ph);
    } else {
      img = CachedNetworkImage(
        imageUrl: url,
        memCacheWidth: cacheW,
        fadeInDuration: const Duration(milliseconds: 120),
        fadeOutDuration: Duration.zero,
        fit: fit,
        width: width,
        height: height,
        placeholder: (_, __) => ph,
        errorWidget: (_, __, ___) => ph,
      );
    }
    return radius == 0
        ? img
        : ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

/// Round profile picture with an initial as fallback.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.image, this.name, this.size = 40});
  final String? image;
  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = (name ?? '').trim().isEmpty
        ? '?'
        : name!.trim().characters.first.toUpperCase();
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: image == null || image!.isEmpty
            ? Container(
                color: Theme.of(context).colorScheme.primary.withAlpha(36),
                alignment: Alignment.center,
                child: Text(initial,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: size * 0.42)),
              )
            : AnyImage(image, width: size, height: size),
      ),
    );
  }
}

/// Plays a post video (http URL or data URL). Tap to play/pause.
class VideoBox extends StatefulWidget {
  const VideoBox(this.src,
      {super.key, this.autoplay = false, this.loop = true, this.cover = false});
  final String src;
  final bool autoplay;
  final bool loop;
  final bool cover;

  @override
  State<VideoBox> createState() => _VideoBoxState();
}

class _VideoBoxState extends State<VideoBox> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final url = mediaUrl(widget.src) ?? '';
    try {
      VideoPlayerController c;
      if (url.startsWith('data:')) {
        if (kIsWeb) {
          c = VideoPlayerController.networkUrl(Uri.parse(url));
        } else {
          final bytes = _decodeData(url);
          if (bytes == null) throw 'bad data';
          final dir = await getTemporaryDirectory();
          final f = File('${dir.path}/v_${url.hashCode}.mp4');
          if (!await f.exists()) await f.writeAsBytes(bytes, flush: true);
          c = VideoPlayerController.file(f);
        }
      } else {
        c = VideoPlayerController.networkUrl(Uri.parse(url));
      }
      await c.initialize();
      await c.setLooping(widget.loop);
      if (widget.autoplay) await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _c = c);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_failed) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
            child: Icon(Icons.videocam_off_rounded,
                color: Colors.white54, size: 36)),
      );
    }
    if (c == null) {
      return const ColoredBox(
          color: Colors.black,
          child: Center(child: CircularProgressIndicator(color: Colors.white)));
    }
    final video = AspectRatio(
        aspectRatio: c.value.aspectRatio == 0 ? 9 / 16 : c.value.aspectRatio,
        child: VideoPlayer(c));
    return GestureDetector(
      onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
      child: ColoredBox(
        color: Colors.black,
        child: Stack(alignment: Alignment.center, children: [
          if (widget.cover)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                    width: c.value.size.width,
                    height: c.value.size.height,
                    child: VideoPlayer(c)),
              ),
            )
          else
            Center(child: video),
          ValueListenableBuilder(
            valueListenable: c,
            builder: (_, v, __) => AnimatedOpacity(
              opacity: v.isPlaying ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                    color: Color(0x66000000), shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 36),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

final _picker = ImagePicker();

String _mimeFor(String path) {
  final p = path.toLowerCase();
  if (p.endsWith('.png')) return 'image/png';
  if (p.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}

/// Lets the person pick photos and returns them as data URLs, shrunk the
/// same way the website does (max 1280 px, ~78% JPEG).
Future<List<String>> pickPhotos(
    {int max = 8, double maxDim = 1280, int quality = 78}) async {
  final files = max == 1
      ? [
          if (await _picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: maxDim,
                  maxHeight: maxDim,
                  imageQuality: quality)
              case final f?)
            f
        ]
      : await _picker.pickMultiImage(
          maxWidth: maxDim,
          maxHeight: maxDim,
          imageQuality: quality,
          limit: max);
  final out = <String>[];
  for (final f in files.take(max)) {
    final bytes = await f.readAsBytes();
    out.add('data:${_mimeFor(f.name)};base64,${base64Encode(bytes)}');
  }
  return out;
}

/// Takes a photo with the camera and returns it as a data URL.
Future<String?> takePhoto({double maxDim = 1280, int quality = 78}) async {
  final f = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: maxDim,
      maxHeight: maxDim,
      imageQuality: quality);
  if (f == null) return null;
  return 'data:image/jpeg;base64,${base64Encode(await f.readAsBytes())}';
}

/// Picks a short video and returns it as a data URL, or throws a readable
/// message when it is too large for the server (about 3 MB).
Future<String?> pickVideo({int maxBytes = 3000000}) async {
  final f = await _picker.pickVideo(
      source: ImageSource.gallery, maxDuration: const Duration(seconds: 60));
  if (f == null) return null;
  final bytes = await f.readAsBytes();
  if (bytes.length > maxBytes) {
    throw 'That video is too large. Please choose one under 3 MB.';
  }
  return 'data:video/mp4;base64,${base64Encode(bytes)}';
}

/// "5m", "3h", "2d", or a date.
String timeAgo(Object? iso) {
  final t = iso is String ? DateTime.tryParse(iso) : null;
  if (t == null) return '';
  final d = DateTime.now().difference(t.toLocal());
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  if (d.inDays < 7) return '${d.inDays}d';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final l = t.toLocal();
  return '${l.day} ${months[l.month - 1]}${l.year == DateTime.now().year ? '' : ' ${l.year}'}';
}
