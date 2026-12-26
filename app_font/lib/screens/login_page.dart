import 'package:material_ui/material_ui.dart';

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

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  void _continueLocally() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MapHomePage()),
    );
  }

  void _submitLogin() {
    if (_account.text.trim().isEmpty) {
      showAppNoticeDialog(
        context,
        title: '账号不能为空',
        message: '请输入邮箱或手机号后再继续。',
        icon: Icons.person_outline_rounded,
      );
      return;
    }
    if (_password.text.isEmpty) {
      showAppNoticeDialog(
        context,
        title: '密码不能为空',
        message: '请输入密码后再继续。',
        icon: Icons.lock_outline_rounded,
      );
      return;
    }
    // Authentication is not backed by a server yet. Keep the demo flow usable
    // by returning to the local map after the form has been completed.
    _continueLocally();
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
                    ],
                  ),
                  const SizedBox(height: 52),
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
                    '登录后同步你的设备与位置记录',
                    style: TextStyle(
                      color: AppleColors.secondaryLabel,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 36),
                  Form(
                    child: Container(
                      decoration: appleCardDecoration(radius: 20),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _account,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppleColors.label,
                            ),
                            decoration: _appleFieldDecoration(
                              label: '账号',
                              hint: '邮箱或手机号',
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
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => showAppNoticeDialog(
                        context,
                        title: '找回密码',
                        message: '密码找回服务尚未接入，请先使用本机体验。',
                        icon: Icons.lock_reset_rounded,
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppleColors.brand,
                      ),
                      child: const Text(
                        '忘记密码？',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ApplePrimaryButton(label: '登录', onPressed: _submitLogin),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    height: 52,
                    decoration: appleCardDecoration(radius: 16),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _continueLocally,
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
                  const SizedBox(height: 36),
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
