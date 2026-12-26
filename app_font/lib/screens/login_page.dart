import 'package:material_ui/material_ui.dart';

import '../services/api_client.dart';
import '../widgets/apple_ui.dart';
import '../widgets/app_notice_dialog.dart';
import 'map_home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _account = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _restoreAccount();
  }

  Future<void> _restoreAccount() async {
    await ApiClient.instance.ensureLoaded();
    if (!mounted) return;
    if (ApiClient.instance.isLoggedIn) {
      _account.text = ApiClient.instance.session!.username;
    }
  }

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  void _enterHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MapHomePage()),
    );
  }

  Future<void> _submitLogin() async {
    if (_submitting) return;
    final account = _account.text.trim();
    final password = _password.text;
    if (account.isEmpty) {
      showAppNoticeDialog(
        context,
        title: '账号不能为空',
        message: '请输入账号后再继续。',
        icon: Icons.person_outline_rounded,
      );
      return;
    }
    if (password.isEmpty) {
      showAppNoticeDialog(
        context,
        title: '密码不能为空',
        message: '请输入密码后再继续。',
        icon: Icons.lock_outline_rounded,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await ApiClient.instance.login(
        username: account,
        password: password,
      );
      if (!mounted) return;
      _enterHome();
    } catch (e) {
      if (!mounted) return;
      showAppNoticeDialog(
        context,
        title: '登录失败',
        message: e.toString().replaceFirst('Exception: ', ''),
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _editServerUrl() async {
    await ApiClient.instance.ensureLoaded();
    if (!mounted) return;
    final ctrl = TextEditingController(text: ApiClient.instance.baseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('服务端地址'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'http://192.168.31.231:8080/api/v1/app',
            helperText: 'WLAN: 192.168.31.231 · 模拟器: 10.0.2.2',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              await ApiClient.instance.setBaseUrl(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: AppleColors.systemGroupedBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(22, 20, 22, 24 + bottomInset),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 44,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          boxShadow: appleCardShadow,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Image.asset(
                            'assets/branding/app_logo.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        '寻迹',
                        style: TextStyle(
                          color: AppleColors.label,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _editServerUrl,
                        tooltip: '配置服务端地址',
                        icon: const Icon(
                          Icons.settings_ethernet_rounded,
                          color: AppleColors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 42),
                  const Text(
                    '欢迎回来',
                    style: TextStyle(
                      color: AppleColors.label,
                      fontSize: 34,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '登录后同步企业信标配置与位置轨迹',
                    style: TextStyle(
                      color: AppleColors.secondaryLabel,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Form(
                    child: Container(
                      decoration: appleCardDecoration(radius: 20),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _account,
                            textInputAction: TextInputAction.next,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppleColors.label,
                            ),
                            decoration: _appleFieldDecoration(
                              label: '账号',
                              hint: '输入账号（如 demo）',
                            ),
                          ),
                          const Divider(
                            height: 1,
                            thickness: 0.6,
                            indent: 18,
                            color: AppleColors.separator,
                          ),
                          TextFormField(
                            controller: _password,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submitLogin(),
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppleColors.label,
                            ),
                            decoration:
                                _appleFieldDecoration(
                                  label: '密码',
                                  hint: '输入密码',
                                ).copyWith(
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () => _hidePassword = !_hidePassword,
                                    ),
                                    icon: Icon(
                                      _hidePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: AppleColors.secondaryLabel,
                                      size: 20,
                                    ),
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  ApplePrimaryButton(
                    label: _submitting ? '正在登录...' : '登录',
                    onPressed: _submitLogin,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    height: 52,
                    decoration: appleCardDecoration(radius: 16),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _enterHome,
                        borderRadius: BorderRadius.circular(16),
                        child: const Center(
                          child: Text(
                            '先体验本机定位',
                            style: TextStyle(
                              color: AppleColors.brand,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Center(
                    child: Text(
                      '继续即表示你同意《服务条款》和《隐私说明》',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppleColors.secondaryLabel,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _appleFieldDecoration({
  required String label,
  required String hint,
}) => InputDecoration(
  prefixIcon: Padding(
    padding: const EdgeInsets.only(left: 18, right: 12),
    child: SizedBox(
      width: 44,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: const TextStyle(
            color: AppleColors.label,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  ),
  prefixIconConstraints: const BoxConstraints(minWidth: 74),
  hintText: hint,
  hintStyle: const TextStyle(color: AppleColors.tertiaryLabel, fontSize: 15),
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
);
