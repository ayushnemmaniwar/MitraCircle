import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/app_store.dart';
import '../theme.dart';
import '../utils.dart';

enum _AuthMode { login, signUp }

class AuthScreen extends StatefulWidget {
  final AppStore store;

  const AuthScreen({required this.store});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _AuthMode _mode = _AuthMode.signUp;
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _busy = false;
  bool _awaitingConfirmation = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode && !_awaitingConfirmation) return;
    setState(() {
      _mode = mode;
      _awaitingConfirmation = false;
      _error = null;
    });
  }

  String _friendlyError(Object err) {
    if (err is AuthException) return err.message;
    return 'Something went wrong. Please try again.';
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!widget.store.supabaseEnabled) {
      setState(() {
        _error =
            'Supabase is not configured. Run with SUPABASE_URL and SUPABASE_ANON_KEY.';
      });
      return;
    }

    final email = _emailCtrl.text.trim().toLowerCase();
    final password = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;

    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }
    if (_mode == _AuthMode.signUp && password != confirm) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_mode == _AuthMode.login) {
        await widget.store.signInWithEmail(email, password);
      } else {
        final signedInNow = await widget.store.signUpWithEmail(email, password);
        if (!mounted) return;
        if (!signedInNow) {
          setState(() {
            _awaitingConfirmation = true;
            _passwordCtrl.clear();
            _confirmCtrl.clear();
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    if (!widget.store.supabaseEnabled) {
      setState(() {
        _error =
            'Supabase is not configured. Run with SUPABASE_URL and SUPABASE_ANON_KEY.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.signInWithGoogle();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _resendConfirmation() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.resendConfirmationEmail(_emailCtrl.text.trim());
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Confirmation email sent again.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _showForgotPasswordSheet() async {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    var sending = false;
    String? sheetError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Reset password',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 6),
              Text(
                'Enter your email and we will send you a password reset link.',
                style: TextStyle(fontSize: 12.5, color: MitraColors.muted),
              ),
              SizedBox(height: 14),
              TextField(
                controller: resetEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Email address',
                  hintText: 'you@company.com',
                ),
              ),
              if (sheetError != null) ...[
                SizedBox(height: 8),
                Text(
                  sheetError!,
                  style: TextStyle(fontSize: 12, color: MitraColors.danger),
                ),
              ],
              SizedBox(height: 14),
              FilledButton(
                onPressed: sending
                    ? null
                    : () async {
                        final email = resetEmailCtrl.text.trim();
                        if (!email.contains('@')) {
                          setSheet(
                            () => sheetError = 'Enter a valid email address.',
                          );
                          return;
                        }
                        if (!widget.store.supabaseEnabled) {
                          setSheet(
                            () => sheetError = 'Supabase is not configured.',
                          );
                          return;
                        }
                        final nav = Navigator.of(ctx);
                        final messenger = ScaffoldMessenger.of(context);
                        setSheet(() {
                          sending = true;
                          sheetError = null;
                        });
                        try {
                          await widget.store.sendPasswordReset(email);
                          nav.pop();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Reset link sent to $email.',
                              ),
                            ),
                          );
                        } catch (e) {
                          setSheet(() => sheetError = _friendlyError(e));
                        } finally {
                          setSheet(() => sending = false);
                        }
                      },
                child: Text(sending ? 'Sending...' : 'Send reset link'),
              ),
            ],
          ),
        ),
      ),
    );
    resetEmailCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hint = detectVerification(_emailCtrl.text);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(22, 24, 22, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _BrandHeader(),
                  SizedBox(height: 26),
                  if (_awaitingConfirmation)
                    _buildConfirmationCard()
                  else
                    _buildAuthForm(hint),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmationCard() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: MitraColors.violetSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.mark_email_read_outlined,
                  color: MitraColors.violetDark,
                  size: 26,
                ),
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Verify your email',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: MitraColors.ink,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'We sent a confirmation link to ${_emailCtrl.text.trim().toLowerCase()}. Open it on this phone to activate your account and continue setup.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: MitraColors.muted,
              ),
            ),
            if (_error != null) ...[
              SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(fontSize: 12.5, color: MitraColors.danger),
              ),
            ],
            SizedBox(height: 18),
            FilledButton(
              onPressed: _busy ? null : _resendConfirmation,
              child: Text(_busy ? 'Sending...' : 'Resend confirmation email'),
            ),
            SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy ? null : () => _switchMode(_AuthMode.login),
              child: Text('Back to Log In'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthForm(({bool verified, String verifiedBy}) hint) {
    final isSignUp = _mode == _AuthMode.signUp;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: MitraColors.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MitraColors.line),
              ),
              child: Row(
                children: [
                  _modeTab('Log In', _AuthMode.login),
                  _modeTab('Sign Up', _AuthMode.signUp),
                ],
              ),
            ),
            SizedBox(height: 18),
            Text(
              isSignUp ? 'Create your account' : 'Welcome back',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: MitraColors.ink,
              ),
            ),
            SizedBox(height: 4),
            Text(
              isSignUp
                  ? 'Use a college or work email for a verified ✓ badge.'
                  : 'Log in to reconnect with your circle.',
              style: TextStyle(fontSize: 12.5, color: MitraColors.muted),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'you@company.com or you@college.ac.in',
                prefixIcon: Icon(Icons.email_outlined, size: 19),
              ),
            ),
            if (isSignUp && _emailCtrl.text.contains('@')) ...[
              SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    hint.verified ? Icons.verified_outlined : Icons.info_outline,
                    size: 14,
                    color: hint.verified ? MitraColors.green : MitraColors.muted,
                  ),
                  SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      hint.verified
                          ? 'Eligible for ${hint.verifiedBy} verification badge'
                          : 'Personal email — unverified badge unless using college/work email.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: hint.verified
                            ? MitraColors.green
                            : MitraColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              obscureText: _obscurePassword,
              textInputAction:
                  isSignUp ? TextInputAction.next : TextInputAction.done,
              onSubmitted: isSignUp ? null : (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: isSignUp ? 'At least 6 characters' : 'Your password',
                prefixIcon: Icon(Icons.lock_outline, size: 19),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            if (isSignUp) ...[
              SizedBox(height: 12),
              TextField(
                controller: _confirmCtrl,
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Confirm password',
                  hintText: 'Re-enter password',
                  prefixIcon: Icon(Icons.lock_outline, size: 19),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                    ),
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
              ),
            ],
            if (!isSignUp)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : _showForgotPasswordSheet,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Forgot password?',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            if (_error != null) ...[
              SizedBox(height: 10),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MitraColors.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: MitraColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(isSignUp ? 'Create Account' : 'Log In'),
            ),
            SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: Divider(color: MitraColors.line)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'OR',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: MitraColors.subtle,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: MitraColors.line)),
              ],
            ),
            SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _busy ? null : _signInWithGoogle,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: MitraColors.line),
                foregroundColor: MitraColors.ink,
              ),
              icon: Icon(Icons.g_mobiledata_rounded,
                  size: 24, color: MitraColors.ink),
              label: Text(
                'Continue with Google',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isSignUp ? 'Already have an account?' : 'New to MitraCircle?',
                  style: TextStyle(fontSize: 12.5, color: MitraColors.muted),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _switchMode(
                            isSignUp ? _AuthMode.login : _AuthMode.signUp,
                          ),
                  child: Text(
                    isSignUp ? 'Log In' : 'Sign Up',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined, size: 13, color: MitraColors.green),
                SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'No exact address, religion, or km distance ever stored.',
                    style: TextStyle(fontSize: 11, color: MitraColors.muted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeTab(String label, _AuthMode mode) {
    final active = _mode == mode;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: _busy ? null : () => _switchMode(mode),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? MitraColors.ink : MitraColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF1B1736).withValues(alpha: 0.22),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              'assets/icon/mitracircle_icon.png',
              width: 74,
              height: 74,
              fit: BoxFit.cover,
            ),
          ),
        ),
        SizedBox(height: 14),
        Text(
          'MitraCircle',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: MitraColors.ink,
            letterSpacing: -0.6,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Find verified peers who share your world in a new city.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: MitraColors.muted),
        ),
      ],
    );
  }
}
