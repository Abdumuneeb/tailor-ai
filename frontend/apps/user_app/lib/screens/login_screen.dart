import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';
import '../app_state.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final name = TextEditingController(text: 'Ali Raza');
  final phone = TextEditingController(text: '+923001111111');
  final city = TextEditingController(text: 'Lahore');
  bool loading = false;
  String? error;
  @override void dispose() { name.dispose(); phone.dispose(); city.dispose(); super.dispose(); }
  Future<void> submit() async {
    setState(() { loading = true; error = null; });
    try {
      final session = await ref.read(authRepositoryProvider).developmentSession(name: name.text.trim(), phone: phone.text.trim(), city: city.text.trim());
      ref.read(sessionProvider.notifier).setSession(session);
    } on AppException catch (exception) { if (mounted) setState(() => error = exception.message); }
    finally { if (mounted) setState(() => loading = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.straighten, size: 46, color: FittingColors.jade), const SizedBox(height: 20), Text('Fitting', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)), const Text('Sign in to save measurements and orders.'), const SizedBox(height: 28), TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')), const SizedBox(height: 12), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number')), const SizedBox(height: 12), TextField(controller: city, decoration: const InputDecoration(labelText: 'City')), if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))), const SizedBox(height: 18), PrimaryButton(label: loading ? 'Connecting…' : 'Continue', icon: Icons.login, onPressed: loading ? null : submit), const SizedBox(height: 10), Text('Development login is active until Firebase credentials are configured.', style: Theme.of(context).textTheme.bodySmall)]))))));
}
