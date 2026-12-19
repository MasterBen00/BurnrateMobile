import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../features/shell/shell.dart';
import '../../state/burnrate_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    if (!store.hasInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!store.canSync) {
      return MobileLoginScreen(store: store);
    }
    return const BurnrateShell();
  }
}

class MobileLoginScreen extends StatefulWidget {
  const MobileLoginScreen({super.key, required this.store});

  final BurnrateStore store;

  @override
  State<MobileLoginScreen> createState() => _MobileLoginScreenState();
}

class _MobileLoginScreenState extends State<MobileLoginScreen> {
  late final TextEditingController _serverController;
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _pending = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;
  String? _error;
  String? _status;

  @override
  void initState() {
    super.initState();
    _serverController = TextEditingController(
      text: widget.store.baseUrl.trim().isEmpty
          ? defaultBackendUrl
          : widget.store.baseUrl.trim(),
    );
    _emailController.text = widget.store.currentUser?.email ?? '';
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _serverController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 34, 20, 24),
          children: [
            const Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xff1c1d1a),
                  foregroundImage: AssetImage('assets/branding/burnrate.png'),
                ),
                SizedBox(width: 12),
                SectionKicker('BURNRATE MOBILE'),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Sign in',
              style: Theme.of(
                context,
              ).textTheme.headlineLarge?.copyWith(fontSize: 42),
            ),
            const SizedBox(height: 8),
            Text(
              widget.store.authError ??
                  'Use the same Burnrate account and backend as the web app. New users can start here without ever opening web.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            CardShell(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                  ),
                  if (_codeSent) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        labelText: '6-digit code',
                        prefixIcon: Icon(Icons.pin_outlined),
                        counterText: '',
                      ),
                    ),
                  ],
                  Material(
                    type: MaterialType.transparency,
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Server settings'),
                      children: [
                        TextField(
                          enabled: !_pending && !_codeSent,
                          controller: _serverController,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Backend URL',
                            prefixIcon: Icon(Icons.link),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _pending || _codeSent
                                ? null
                                : () => _serverController.text =
                                      defaultBackendUrl,
                            child: const Text('Use default server'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _pending
                          ? null
                          : _codeSent
                          ? _verifyCode
                          : _requestCode,
                      icon: _pending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _codeSent
                                  ? Icons.login
                                  : Icons.mark_email_unread_outlined,
                            ),
                      label: Text(
                        _codeSent ? 'Verify and sync' : 'Email me a code',
                      ),
                    ),
                  ),
                  if (_codeSent) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            onPressed: _pending || _resendSeconds > 0
                                ? null
                                : _requestCode,
                            icon: const Icon(Icons.refresh),
                            label: Text(
                              _resendSeconds > 0
                                  ? 'Resend in ${_resendSeconds}s'
                                  : 'Resend code',
                            ),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: _pending
                                ? null
                                : () => setState(() {
                                    _codeSent = false;
                                    _codeController.clear();
                                    _error = null;
                                    _status = null;
                                    _resendSeconds = 0;
                                    _resendTimer?.cancel();
                                  }),
                            child: const Text('Different email'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (_status != null) ...[
              const SizedBox(height: 12),
              StatusBox(text: _status!, color: emerald),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              StatusBox(text: _error!, color: rose),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _requestCode() async {
    setState(() {
      _pending = true;
      _error = null;
      _status = null;
    });
    try {
      await widget.store.requestLoginCode(
        serverUrl: _serverController.text,
        email: _emailController.text,
      );
      setState(() {
        _codeSent = true;
        _status = 'Check your email for a Burnrate sign-in code.';
      });
      _startResendTimer();
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  Future<void> _verifyCode() async {
    setState(() {
      _pending = true;
      _error = null;
      _status = null;
    });
    try {
      await widget.store.verifyLoginCode(
        serverUrl: _serverController.text,
        email: _emailController.text,
        code: _codeController.text,
      );
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 45);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
        return;
      }
      setState(() => _resendSeconds -= 1);
    });
  }
}

class StatusBox extends StatelessWidget {
  const StatusBox({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.28)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(text, style: TextStyle(color: color, fontSize: 13)),
      ),
    );
  }
}
