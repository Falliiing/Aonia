import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import 'cloud_art.dart';
import 'design.dart';
import 'social_widgets.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.user,
    required this.onArchive,
    this.onLogin,
    this.membership,
    this.pendant,
    this.total,
    this.background,
    this.deviceCover,
    this.onEditCover,
    this.onConnections,
  });
  final SocialUser? user;
  final Future<Membership?>? membership;
  final Future<String?>? pendant, total, background;
  final Future<Uint8List?>? deviceCover;
  final ValueChanged<BuildContext>? onEditCover;
  final ValueChanged<bool>? onConnections;
  final VoidCallback? onArchive, onLogin;

  @override
  Widget build(BuildContext context) {
    final account = user, colors = palette(context);
    final radius = BorderRadius.circular(40);
    final ground = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(const Color(0xff515366), colors.accent, .45)!,
            const Color(0xff364855),
            const Color(0xff26303c),
          ],
        ),
      ),
    );
    final fallback = Stack(
      key: const ValueKey('profile-ambient-background'),
      fit: StackFit.expand,
      children: [
        ground,
        if (account?.avatar case final String avatar)
          ImageFiltered(
            key: const ValueKey('profile-blurred-avatar'),
            imageFilter: ui.ImageFilter.blur(
              sigmaX: 24,
              sigmaY: 24,
              tileMode: ui.TileMode.clamp,
            ),
            child: CloudArt(avatar, pixels: 320, placeholder: ground),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth > 540;
        final corner =
            (146.0 + (MediaQuery.textScalerOf(context).scale(14) - 14) * 3)
                .clamp(146.0, math.max(146.0, bounds.maxWidth * .5))
                .toDouble();
        return ClipRRect(
          borderRadius: radius,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: FutureBuilder<Uint8List?>(
                  key: ValueKey(account?.id),
                  future: deviceCover,
                  builder: (context, local) {
                    final bytes = deviceCover == null ? null : local.data;
                    final cloud = FutureBuilder<String?>(
                      future: background,
                      builder: (context, result) {
                        final url = preferredCover([
                          result.data,
                          account?.cover,
                        ]);
                        return url == null
                            ? fallback
                            : CloudArt(
                                url,
                                key: ValueKey('profile-cover-$url'),
                                placeholder: fallback,
                                alternatives: [
                                  preferredCover([account?.cover]),
                                ],
                                pixels:
                                    (bounds.maxWidth *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .ceil()
                                        .clamp(480, 2400),
                              );
                      },
                    );
                    return softSwap(
                      context,
                      expand: true,
                      child: bytes == null
                          ? cloud
                          : Image.memory(
                              bytes,
                              key: ObjectKey(bytes),
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                              errorBuilder: (context, error, stack) => cloud,
                            ),
                    );
                  },
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: colors.high
                          ? const [Color(0xa5111722), Color(0xec0c1019)]
                          : const [
                              Color(0x12102029),
                              Color(0x35121c29),
                              Color(0x98101722),
                            ],
                      stops: colors.high ? null : const [0, .36, 1],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  22,
                  wide ? 27 : corner * .42,
                  22,
                  22,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Center(
                        child: SizedBox.square(
                          dimension: wide ? 106 : 96,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0x5cffffff),
                                  border: Border.all(
                                    color: const Color(0xbdffffff),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x4220313d),
                                      blurRadius: 14,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: SocialImage(
                                  account?.avatar,
                                  size: wide ? 75 : 68,
                                ),
                              ),
                              FutureBuilder<String?>(
                                future: pendant,
                                builder: (context, result) {
                                  final frame = account?.pendant ?? result.data;
                                  return softSwap(
                                    context,
                                    expand: true,
                                    child: frame == null
                                        ? const SizedBox.shrink()
                                        : Image.network(
                                            frame,
                                            key: ValueKey('pendant-$frame'),
                                            fit: BoxFit.contain,
                                            excludeFromSemantics: true,
                                            errorBuilder: (_, error, stack) =>
                                                const SizedBox.shrink(),
                                            frameBuilder:
                                                (context, child, frame, sync) =>
                                                    artworkFrame(
                                                      context,
                                                      child,
                                                      frame,
                                                      sync,
                                                      const SizedBox.shrink(),
                                                    ),
                                          ),
                                  );
                                },
                              ),
                              if (account?.avatarBadge case final String badge)
                                Positioned(
                                  bottom: 7,
                                  right: 8,
                                  child: SizedBox.square(
                                    dimension: 23,
                                    child: Image.network(
                                      badge,
                                      excludeFromSemantics: true,
                                      errorBuilder: (_, error, stack) =>
                                          const SizedBox.shrink(),
                                      frameBuilder:
                                          (context, child, frame, sync) =>
                                              artworkFrame(
                                                context,
                                                child,
                                                frame,
                                                sync,
                                                const SizedBox.shrink(),
                                              ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 5,
                      children: [
                        Text(
                          account?.name ?? '我的音乐主页',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: type(
                            26,
                            weight: FontWeight.w700,
                            color: white,
                          ),
                        ),
                        FutureBuilder<Membership?>(
                          future: membership,
                          builder: (context, result) {
                            final member = result.data ?? account?.membership;
                            return softSwap(
                              context,
                              sizeAxis: Axis.horizontal,
                              child: member == null
                                  ? const SizedBox.shrink()
                                  : _Badge(
                                      key: ValueKey((
                                        member.tier,
                                        member.level,
                                      )),
                                      label: [
                                        member.label,
                                        if (member.tier !=
                                                MemberTier.standard &&
                                            (member.level ?? 0) > 0)
                                          '${member.level}',
                                      ].join(' '),
                                      premium:
                                          member.tier != MemberTier.standard,
                                    ),
                            );
                          },
                        ),
                        if (account?.level case final int level)
                          _Badge(label: 'Lv.$level'),
                      ],
                    ),
                    if (account != null && account.signature.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          account.signature,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: type(13, color: const Color(0xfff0f1f3)),
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (account != null)
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 18,
                        children: [
                          _Stat(
                            '关注',
                            account.follows,
                            onConnections == null
                                ? null
                                : () => onConnections!(false),
                          ),
                          Container(
                            width: 1,
                            height: 19,
                            color: const Color(0x71ffffff),
                          ),
                          _Stat(
                            '粉丝',
                            account.followers,
                            onConnections == null
                                ? null
                                : () => onConnections!(true),
                          ),
                        ],
                      )
                    else if (onLogin != null)
                      SpringTap(
                        label: '扫码登录',
                        onTap: onLogin,
                        hint: false,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 19,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x39091722),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0x99ffffff)),
                          ),
                          child: Text(
                            '扫码登录',
                            style: type(
                              14,
                              weight: FontWeight.w600,
                              color: white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: white.withValues(alpha: .38)),
                    ),
                  ),
                ),
              ),
              if (onEditCover != null)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Builder(
                    builder: (button) => RoundTool(
                      key: const ValueKey('edit-profile-cover'),
                      label: '本机主页背景',
                      icon: CupertinoIcons.photo,
                      size: 37,
                      iconSize: 17,
                      color: white,
                      fill: const Color(0x75141922),
                      onTap: () => onEditCover!(button),
                    ),
                  ),
                ),
              if (onArchive != null)
                Positioned(
                  right: 0,
                  top: 0,
                  width: corner,
                  height: corner,
                  child: FutureBuilder<String?>(
                    future: total,
                    builder: (context, snapshot) => _ArchiveCorner(
                      value:
                          snapshot.data ??
                          (snapshot.connectionState == ConnectionState.waiting
                              ? '读取中'
                              : snapshot.hasError
                              ? socialError(snapshot.error)
                              : null),
                      guest: account == null,
                      onTap: onArchive!,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({super.key, required this.label, this.premium = false});
  final String label;
  final bool premium;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: premium ? const Color(0xfff5dbab) : const Color(0x7d182431),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: premium ? const Color(0xffffebc6) : const Color(0x70ffffff),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      child: Text(
        label,
        style: type(
          11,
          weight: FontWeight.w700,
          color: premium ? const Color(0xff4b3020) : white,
        ),
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.onTap);
  final String label;
  final int? value;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final count = value,
        number = count == null
            ? '—'
            : count < 10000
            ? '$count'
            : '${(count / 10000).toStringAsFixed(1)}万';
    return SpringTap(
      key: ValueKey('connections-$label'),
      label: '$label：${count ?? '未公开'}',
      onTap: onTap,
      hint: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: number,
                style: mono(
                  17,
                  color: white,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              TextSpan(
                text: '  $label',
                style: type(13, color: const Color(0xfff4f4f6)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoldShape extends CustomClipper<Path> {
  const _FoldShape();
  @override
  Path getClip(Size size) {
    final width = size.width, height = size.height;
    return Path()
      ..moveTo(12, 0)
      ..lineTo(width, 0)
      ..lineTo(width, height - 12)
      ..quadraticBezierTo(width, height + 4, width - 12, height - 8)
      ..lineTo(6, 9)
      ..quadraticBezierTo(-4, 0, 12, 0)
      ..close();
  }

  @override
  bool shouldReclip(_FoldShape oldClipper) => false;
}

class _ArchiveCorner extends StatelessWidget {
  const _ArchiveCorner({
    required this.value,
    required this.guest,
    required this.onTap,
  });
  final String? value;
  final bool guest;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _FoldShape(),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 4, sigmaY: 4),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x77365963), Color(0xac243a48), Color(0x99597681)],
          ),
        ),
        child: SpringTap(
          key: const ValueKey('listening-archive'),
          label: '听歌档案，累计听歌${value ?? (guest ? '，登录后查看' : '时长暂不可用')}',
          hint: false,
          onTap: onTap,
          child: Align(
            alignment: const Alignment(.79, -.66),
            child: FractionallySizedBox(
              widthFactor: .55,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.headphones, color: white, size: 16),
                  const SizedBox(height: 3),
                  Text('累计听歌', style: type(10, color: white)),
                  const SizedBox(height: 2),
                  softSwap(
                    context,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value ?? (guest ? '登录查看' : '暂无统计'),
                        key: ValueKey(value ?? guest),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type(13, color: white, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
