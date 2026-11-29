import 'package:material_ui/material_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import 'design.dart';
import 'feature_account.dart';
import 'feature_layout.dart';
import 'frosted.dart';
import 'social_profile.dart';
import 'social_widgets.dart';

class InboxPage extends StatefulWidget {
  const InboxPage({super.key, required this.studio, required this.viewer});
  final StudioController studio;
  final SocialUser viewer;
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  int revision = 0;
  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: '私信',
    child: SocialFeed<SocialThread>(
      key: ValueKey(revision),
      load: (offset, _) =>
          SocialApi(widget.studio.backend.runFeature)
              .inbox(widget.viewer.id, offset),
      identity: (item) => item.peer.id,
      empty: '暂无私信',
      row: (item, items) => ListTile(
        key: ValueKey('thread-${item.peer.id}'),
        contentPadding: EdgeInsets.zero,
        leading: SocialImage(item.peer.avatar),
        title: Text(item.peer.name),
        subtitle: Text(
          item.preview,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: item.unread > 0
            ? Badge(label: Text(item.unread > 99 ? '99+' : '${item.unread}'))
            : null,
        onTap: () async {
          await openSocial(
            context,
            ConversationPage(
              studio: widget.studio,
              peer: item.peer,
              viewer: widget.viewer,
            ),
          );
          if (mounted) setState(() => revision++);
        },
      ),
    ),
  );
}

class ConversationPage extends StatefulWidget {
  const ConversationPage({
    super.key,
    required this.studio,
    required this.peer,
    this.viewer,
  });
  final StudioController studio;
  final SocialUser peer;
  final SocialUser? viewer;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  final draft = TextEditingController(), scroll = ScrollController();
  final timeline = <SocialMessage>[];
  SocialUser? viewer;
  int? next = 0;
  bool loading = false,
      sending = false,
      guest = false,
      initial = true,
      retryRefresh = false;
  String? readError, sendError;
  String? arriving;
  @override
  void initState() {
    super.initState();
    viewer = widget.viewer;
    read();
  }

  Future<void> read({bool refresh = false}) async {
    if (loading || sending || !refresh && next == null) return;
    setState(() {
      loading = true;
      readError = null;
    });
    try {
      viewer ??= await api.me();
      if (!mounted) return;
      guest = viewer == null;
      if (guest) return;
      final page = await api.history(widget.peer.id, refresh ? 0 : next!);
      if (!mounted) return;
      setState(() {
        if (refresh) {
          final sent = timeline
              .where((item) => item.id.startsWith('sent:'))
              .toList();
          for (final item in page.items.where(
            (item) => item.sender == viewer!.id,
          )) {
            final index = sent.indexWhere(
              (local) =>
                  local.text == item.text &&
                  (local.time - item.time).abs() < 120000,
            );
            if (index >= 0) sent.removeAt(index);
          }
          timeline
            ..clear()
            ..addAll(sent);
        }
        final known = timeline.map((item) => item.id).toSet();
        timeline.addAll(page.items.where((item) => known.add(item.id)));
        next = page.next;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          readError = socialError(error);
          retryRefresh = refresh;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          initial = false;
          loading = false;
        });
      }
    }
  }

  Future<void> send() async {
    final text = draft.text.trim();
    if (text.isEmpty ||
        viewer == null ||
        viewer!.id == widget.peer.id ||
        sending ||
        loading) {
      return;
    }
    setState(() {
      sending = true;
      sendError = null;
    });
    try {
      await api.send(widget.peer.id, text);
      if (!mounted) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      setState(() {
        arriving = 'sent:${DateTime.now().microsecondsSinceEpoch}';
        timeline.insert(0, SocialMessage(arriving!, viewer!.id, text, now));
        draft.clear();
      });
      if (scroll.hasClients) scroll.jumpTo(0);
    } catch (error) {
      if (mounted) setState(() => sendError = socialError(error));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    draft.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final peer = widget.peer;
    return FeatureFrame(
      name: peer.name,
      trailing: RoundTool(
        label: '查看主页',
        icon: Icons.person_outline_rounded,
        onTap: () =>
            openSocial(context, ProfilePage(studio: widget.studio, peer: peer)),
      ),
      child: guest
          ? Center(
              child: SocialNotice(
                '登录后查看私信',
                label: '扫码登录',
                onAction: () async {
                  await openSocial(
                    context,
                    QrAccountPage(call: widget.studio.backend.runFeature),
                  );
                  if (mounted) read(refresh: true);
                },
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: initial
                      ? const Center(child: CircularProgressIndicator())
                      : readError != null && timeline.isEmpty
                      ? Center(
                          child: SocialNotice(
                            readError!,
                            onAction: () => read(refresh: true),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => read(refresh: true),
                          child: ListView.builder(
                            controller: scroll,
                            reverse: true,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            itemCount: timeline.length + 1,
                            itemBuilder: (context, index) {
                              if (index == timeline.length) {
                                if (readError != null) {
                                  return SocialNotice(
                                    readError!,
                                    onAction: () => read(refresh: retryRefresh),
                                  );
                                }
                                if (loading) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }
                                if (timeline.isEmpty) {
                                  return const SocialNotice('暂无聊天记录');
                                }
                                return next == null
                                    ? const SizedBox.shrink()
                                    : TextButton(
                                        onPressed: read,
                                        child: const Text('更早的消息'),
                                      );
                              }
                              final message = timeline[index],
                                  mine = message.sender == viewer?.id;
                              final bubble = Align(
                                key: ValueKey('message-${message.id}'),
                                alignment: mine
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * .73,
                                  ),
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: mine
                                        ? const Color(0xffdcefd6)
                                        : const Color(0xffe9ede8),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: SelectableText(
                                    message.text,
                                    style: type(15),
                                  ),
                                ),
                              );
                              if (message.id != arriving || quiet(context)) {
                                return bubble;
                              }
                              return TweenAnimationBuilder<double>(
                                key: ValueKey('arrival-${message.id}'),
                                duration: const Duration(milliseconds: 155),
                                curve: cleanEase,
                                tween: Tween(begin: 0, end: 1),
                                onEnd: () {
                                  if (arriving == message.id) arriving = null;
                                },
                                builder: (context, value, child) => Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, 5 * (1 - value)),
                                    child: child,
                                  ),
                                ),
                                child: bubble,
                              );
                            },
                          ),
                        ),
                ),
                if (sendError != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 5,
                    ),
                    child: Text(
                      sendError!,
                      style: type(
                        13,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (viewer != null && peer.id != viewer!.id)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: FrostedSurface(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const ValueKey('message-draft'),
                                controller: draft,
                                readOnly: sending,
                                minLines: 1,
                                maxLines: 4,
                                onChanged: (_) => setState(() {}),
                                decoration: const InputDecoration(
                                  hintText: '写私信',
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            RoundTool(
                              key: const ValueKey('message-send'),
                              label: '发送私信',
                              icon: Icons.send_rounded,
                              color: pine,
                              onTap:
                                  sending ||
                                      loading ||
                                      draft.text.trim().isEmpty
                                  ? null
                                  : send,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
