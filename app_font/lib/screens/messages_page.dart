import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../widgets/apple_ui.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  bool _loading = false;
  List<AppMessage> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await ApiClient.instance.ensureLoaded();
    if (!ApiClient.instance.isLoggedIn) return;
    setState(() => _loading = true);
    try {
      final res = await ApiClient.instance.fetchMessages();
      if (mounted) setState(() => _items = res.list);
    } catch (_) {
      // Keep existing list on network error.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(AppMessage msg) async {
    if (msg.isRead) return;
    try {
      await ApiClient.instance.markMessageRead(msg.id);
      await _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppleColors.systemGroupedBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          '消息中心',
          style: TextStyle(
            color: AppleColors.label,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: AppleColors.label),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 60),
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
                    decoration: appleCardDecoration(radius: 24),
                    child: const Column(
                      children: [
                        AppleIconBadge(
                          icon: Icons.notifications_none_rounded,
                          color: AppleColors.brand,
                          size: 64,
                          iconSize: 30,
                          radius: 20,
                        ),
                        SizedBox(height: 16),
                        Text(
                          '暂无推送消息',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: AppleColors.label,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          '管理平台发送的通知与告警会显示在这里，下拉可刷新。',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppleColors.secondaryLabel,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  final m = _items[index];
                  final t = m.createdAt.toLocal();
                  final timeStr =
                      '${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} '
                      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                  final isAlert = m.msgType == 'alert';
                  return Container(
                    decoration: appleCardDecoration(radius: 20),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _markRead(m),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppleIconBadge(
                                icon: isAlert
                                    ? Icons.warning_amber_rounded
                                    : Icons.campaign_rounded,
                                color: isAlert
                                    ? AppleColors.orange
                                    : AppleColors.brand,
                                size: 40,
                                iconSize: 20,
                                radius: 13,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (!m.isRead)
                                          Container(
                                            width: 7,
                                            height: 7,
                                            margin: const EdgeInsets.only(
                                              right: 6,
                                            ),
                                            decoration: const BoxDecoration(
                                              color: Color(0xFFFF3B30),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        Expanded(
                                          child: Text(
                                            m.title,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: AppleColors.label,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          timeStr,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppleColors.tertiaryLabel,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      m.content,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        color: AppleColors.secondaryLabel,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
