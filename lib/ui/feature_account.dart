import 'dart:async';
import 'dart:typed_data';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../api/netease.dart';
import '../features/service.dart';
import 'design.dart';
import 'feature_layout.dart';

class QrAccountPage extends StatefulWidget {
  const QrAccountPage({
    super.key,
    required this.call,
    this.onAccountChanged,
    this.signedIn = false,
  });
  final FeatureCall call;
  final VoidCallback? onAccountChanged;
  final bool signedIn;
  @override
  State<QrAccountPage> createState() => _QrAccountPageState();
}

class _QrAccountPageState extends State<QrAccountPage>
    with WidgetsBindingObserver {
  late final flow = AccountFlow(widget.call);
  Timer? timer;
  String? keyValue, error;
  Uint8List? image;
  QrPhase? phase;
  bool busy = false, active = true;
  @override
  void initState() {
    super.initState();
    if (widget.signedIn) phase = QrPhase.authorized;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    if (active) {
      schedule();
    } else {
      timer?.cancel();
    }
  }

  void schedule() {
    timer?.cancel();
    if (mounted &&
        active &&
        !busy &&
        (phase == QrPhase.waiting || phase == QrPhase.scanned) &&
        error == null) {
      timer = Timer(const Duration(seconds: 3), check);
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    timer?.cancel();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (failure) {
      if (mounted) {
        error = failure is FeatureFailure ? failure.message : '登录服务暂不可用';
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        schedule();
      }
    }
  }

  Future<void> start() => run(() async {
    image = null;
    keyValue = null;
    phase = null;
    final code = await flow.start();
    if (!mounted) return;
    keyValue = code.key;
    image = code.image;
    phase = QrPhase.waiting;
  });
  Future<void> check() => run(() async {
    final value = await flow.check(keyValue!);
    if (!mounted) return;
    phase = value;
    if (value == QrPhase.expired || value == QrPhase.authorized) image = null;
    if (value == QrPhase.authorized) widget.onAccountChanged?.call();
    if (value == QrPhase.authorized &&
        ModalRoute.isCurrentOf(context) == true &&
        Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  });
  Future<void> logout() async {
    if (!await confirmFeature(context, '退出登录') || !mounted) return;
    await run(() async {
      FeatureReply(await widget.call(NeteaseEndpoint.logout, {}))
          .requireSuccess();
      widget.onAccountChanged?.call();
      if (mounted) {
        phase = null;
        keyValue = null;
        image = null;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: phase == QrPhase.authorized ? '账号' : '扫码登录',
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            softSwap(
              context,
              child: image != null
                  ? Image.memory(
                      image!,
                      key: const ValueKey('account-qr'),
                      width: 190,
                      height: 190,
                      filterQuality: FilterQuality.none,
                      semanticLabel: '网易云登录二维码',
                    )
                  : Icon(
                      phase == QrPhase.authorized
                          ? CupertinoIcons.checkmark_seal
                          : CupertinoIcons.qrcode,
                      key: ValueKey(phase == QrPhase.authorized),
                      size: 84,
                      color: palette(context).accent,
                    ),
            ),
            const SizedBox(height: 20),
            softSwap(
              context,
              child: Text(
                error ?? phase?.label ?? '网易云账号',
                key: ValueKey(error ?? phase?.label),
                style: type(20, weight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 18),
            softSwap(
              context,
              child: busy && image == null
                  ? const GlassActivity()
                  : phase == QrPhase.authorized
                  ? ActionPill('退出登录', onTap: busy ? null : logout)
                  : image == null
                  ? ActionPill(
                      phase == QrPhase.expired ? '重新生成' : '获取登录码',
                      primary: true,
                      key: const ValueKey('qr-start'),
                      onTap: busy ? null : start,
                    )
                  : ActionPill(
                      '检查状态',
                      key: const ValueKey('qr-check'),
                      onTap: busy ? null : check,
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}
