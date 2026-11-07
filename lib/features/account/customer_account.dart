part of '../../main.dart';

class SetupRequiredPolicyScreen extends StatefulWidget {
  const SetupRequiredPolicyScreen({
    super.key,
    required this.title,
    required this.policyName,
  });
  final String title, policyName;
  @override
  State<SetupRequiredPolicyScreen> createState() => _PublishedPolicyState();
}

class _PublishedPolicyState extends State<SetupRequiredPolicyScreen> {
  Future<Map<String, dynamic>>? _page;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_page != null) return;
    final repository = StoreRuntime.maybeOf(context)?.repository;
    if (repository is CustomerServices) {
      final name = widget.policyName.toLowerCase();
      final key = name.contains('privacy')
          ? 'privacy'
          : name.contains('term')
          ? 'terms'
          : name.contains('return')
          ? 'returns'
          : name.contains('shipping')
          ? 'shipping'
          : name;
      _page = (repository as CustomerServices).publishedContent(key);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _page,
      builder: (context, snapshot) {
        if (_page == null || snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'This policy has not been published or could not be loaded. Contact the store for the official copy. ${snapshot.hasError ? describeError(snapshot.error!) : ''}',
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final page = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              '${page['title']}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text('Published version ${page['version']}'),
            const SizedBox(height: 20),
            ExperienceRichText(
              markdown: '${page['bodyMd'] ?? ''}',
              maxLength: 128000,
              onAction: (action) {
                final uri = Uri.tryParse(action['url'] as String? ?? '');
                if (uri != null &&
                    uri.scheme == 'https' &&
                    uri.host.isNotEmpty &&
                    uri.userInfo.isEmpty) {
                  unawaited(
                    launchUrl(uri, mode: LaunchMode.externalApplication),
                  );
                }
              },
            ),
          ],
        );
      },
    ),
  );
}

class CustomerAccountScreen extends StatefulWidget {
  const CustomerAccountScreen({super.key, required this.repository});
  final StoreRepository repository;
  @override
  State<CustomerAccountScreen> createState() => _CustomerAccountState();
}

class _CustomerAccountState extends State<CustomerAccountScreen> {
  final _name = TextEditingController(),
      _phone = TextEditingController(),
      _proof = TextEditingController(),
      _confirm = TextEditingController(),
      _registeredPhone = TextEditingController();
  Map<String, dynamic>? _profile;
  String? _error, _notice;
  bool _busy = false, _loaded = false;
  CustomerServices? get _service => widget.repository is CustomerServices
      ? widget.repository as CustomerServices
      : null;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (_service == null) return;
    try {
      final profile = await _service!.accountProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _name.text = profile['fullName'] as String? ?? '';
        _phone.text = profile['phone'] as String? ?? '';
        _loaded = true;
      });
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _proof,
      _confirm,
      _registeredPhone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action();
      if (mounted) setState(() => _notice = success);
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _profile?['email'] as String?;
    return Scaffold(
      appBar: AppBar(title: const Text('Account & data')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.error)),
          if (_notice != null) Text(_notice!),
          if (!_loaded && _service != null && _error == null)
            const LinearProgressIndicator(),
          if (_service == null)
            const Text('Account services require a connected store.'),
          if (_loaded) ...[
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Full name'),
              maxLength: 120,
            ),
            TextField(
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Contact phone'),
              keyboardType: TextInputType.phone,
              maxLength: 20,
            ),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => _service!.updateAccountProfile(
                        _name.text.trim(),
                        _phone.text.trim(),
                      ),
                      'Profile saved.',
                    ),
              child: const Text('Save profile'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                      final data = await _service!.exportAccount();
                      await SharePlus.instance.share(
                        ShareParams(
                          files: [
                            XFile.fromData(
                              Uint8List.fromList(
                                utf8.encode(
                                  const JsonEncoder.withIndent(
                                    '  ',
                                  ).convert(data),
                                ),
                              ),
                              mimeType: 'application/json',
                              name: 'jimmy-wax-account.json',
                            ),
                          ],
                        ),
                      );
                    }, 'Account export prepared.'),
              child: const Text('Export my account data'),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CustomerRecoveryScreen(service: _service!),
                ),
              ),
              child: const Text('Password reset & email verification'),
            ),
            const Divider(),
            Text(
              'Delete account',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text(
              'This erases personal account data. Financial order records are retained. Open orders must be completed or cancelled first.',
            ),
            if (email == null) ...[
              TextField(
                controller: _registeredPhone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Your registered mobile number',
                ),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => widget.repository.requestPhoneOtp(
                          _registeredPhone.text.trim(),
                        ),
                        'A fresh deletion code was requested.',
                      ),
                child: const Text('Request confirmation code'),
              ),
            ],
            TextField(
              controller: _proof,
              obscureText: email != null,
              keyboardType: email == null
                  ? TextInputType.number
                  : TextInputType.text,
              decoration: InputDecoration(
                labelText: email == null
                    ? 'Fresh 6-digit code'
                    : 'Current password',
              ),
            ),
            TextField(
              controller: _confirm,
              decoration: const InputDecoration(
                labelText: 'Type DELETE to confirm',
              ),
              onChanged: (_) => setState(() {}),
            ),
            FilledButton(
              onPressed: _busy || _confirm.text != 'DELETE'
                  ? null
                  : () => _run(() async {
                      await _service!.deleteCustomerAccount(
                        password: email != null ? _proof.text : null,
                        code: email == null ? _proof.text : null,
                      );
                      if (context.mounted) Navigator.pop(context);
                    }, 'Account deleted.'),
              child: const Text('Permanently delete my account'),
            ),
          ],
        ],
      ),
    );
  }
}

class CustomerRecoveryScreen extends StatefulWidget {
  const CustomerRecoveryScreen({super.key, required this.service});
  final CustomerServices service;
  @override
  State<CustomerRecoveryScreen> createState() => _CustomerRecoveryState();
}

class _CustomerRecoveryState extends State<CustomerRecoveryScreen> {
  final _email = TextEditingController(),
      _token = TextEditingController(),
      _password = TextEditingController();
  String? _error, _notice;
  bool _busy = false;
  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String notice) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) setState(() => _notice = notice);
    } catch (error) {
      if (mounted) setState(() => _error = describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recover or verify account')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Account email'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => _run(
                  () => widget.service.requestPasswordReset(_email.text.trim()),
                  'If this account exists, a reset code has been emailed.',
                ),
          child: const Text('Request password reset'),
        ),
        TextField(
          controller: _token,
          decoration: const InputDecoration(labelText: 'Code from your email'),
        ),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'New password (at least 10 characters)',
          ),
        ),
        FilledButton(
          onPressed: _busy
              ? null
              : () => _run(
                  () => widget.service.resetAccountPassword(
                    _token.text.trim(),
                    _password.text,
                  ),
                  'Password reset. Sign in with the new password.',
                ),
          child: const Text('Reset password'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => _run(
                  () => widget.service.verifyAccountEmail(_token.text.trim()),
                  'Email verified.',
                ),
          child: const Text('Verify email with this code'),
        ),
        if (_notice != null) Text(_notice!),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: AppColors.error)),
      ],
    ),
  );
}

class CustomerNotificationScreen extends StatefulWidget {
  const CustomerNotificationScreen({
    super.key,
    required this.service,
    required this.preferences,
  });
  final CustomerServices service;
  final ValueNotifier<Map<String, bool>> preferences;
  @override
  State<CustomerNotificationScreen> createState() =>
      _CustomerNotificationState();
}

class _CustomerNotificationState extends State<CustomerNotificationScreen> {
  late Future<List<Map<String, dynamic>>> _items = widget.service
      .notifications();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notifications'),
      actions: [
        IconButton(
          tooltip: 'Refresh notifications',
          onPressed: () =>
              setState(() => _items = widget.service.notifications()),
          icon: const Icon(Icons.refresh),
        ),
        IconButton(
          tooltip: 'Notification preferences',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  NotificationPreferencesScreen(settings: widget.preferences),
            ),
          ),
          icon: const Icon(Icons.settings),
        ),
      ],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(describeError(snapshot.error!)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.isEmpty) {
          return const Center(child: Text('You are up to date.'));
        }
        return ListView(
          children: [
            for (final item in snapshot.data!)
              ListTile(
                leading: Icon(
                  item['read'] == true
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                ),
                title: Text('${item['title']}'),
                subtitle: Text('${item['body']}'),
                onTap: () async {
                  try {
                    await widget.service.readNotification(item['id'] as String);
                    if (mounted) {
                      setState(() => _items = widget.service.notifications());
                    }
                    final id = (item['data'] as Map?)?['orderId'];
                    if (id is String) {
                      final order = await widget.service.orderDetail(id);
                      if (context.mounted) {
                        await Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => TrackingScreen(order: order),
                          ),
                        );
                      }
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(describeError(error))),
                      );
                    }
                  }
                },
              ),
          ],
        );
      },
    ),
  );
}
