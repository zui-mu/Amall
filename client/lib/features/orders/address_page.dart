// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import 'address.dart';
import 'address_repository.dart';

class AddressPage extends StatefulWidget {
  const AddressPage({
    super.key,
    required this.repository,
    this.selectionMode = false,
    this.selectedAddressId,
  });

  final AddressRepository repository;
  final bool selectionMode;
  final int? selectedAddressId;

  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends State<AddressPage> {
  List<Address> _addresses = const <Address>[];
  bool _loading = true;
  Object? _error;
  int? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.repository.fetchAddresses();
      if (!mounted) return;
      setState(() {
        _addresses = list;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  Future<void> _openEdit([Address? address]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddressEditPage(
          repository: widget.repository,
          address: address,
        ),
      ),
    );
    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _delete(Address address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('address-delete-dialog'),
        title: const Text('删除收货地址？'),
        content: Text('确定删除 ${address.recipient} 的地址吗？'),
        actions: [
          TextButton(
            key: const Key('address-delete-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('address-delete-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyId = address.id);
    try {
      await widget.repository.deleteAddress(address.id);
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (mounted) {
        _showError(error is ApiException ? error.message : '删除地址失败');
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _setDefault(Address address) async {
    setState(() => _busyId = address.id);
    try {
      await widget.repository.updateAddress(
        address.id,
        AddressDraft.fromAddress(address, isDefault: true),
      );
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (mounted) {
        _showError(error is ApiException ? error.message : '设置默认地址失败');
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.selectionMode ? '选择收货地址' : '收货地址')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('address-add'),
        onPressed: _loading ? null : () => _openEdit(),
        icon: const Icon(Icons.add),
        label: const Text('新增地址'),
      ),
      body: SafeArea(child: _buildBody(context, theme)),
    );
  }

  Widget _buildBody(BuildContext context, ThemeData theme) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(key: Key('address-loading')),
      );
    }
    final error = _error;
    if (error != null) {
      return Center(
        key: const Key('address-error'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 44, color: theme.colorScheme.outline),
              const SizedBox(height: 10),
              Text(error is ApiException ? error.message : '地址加载失败'),
              const SizedBox(height: 12),
              OutlinedButton(
                key: const Key('address-retry'),
                onPressed: _load,
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }
    if (_addresses.isEmpty) {
      return Center(
        key: const Key('address-empty'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on_outlined, size: 56, color: theme.colorScheme.outline),
              const SizedBox(height: 12),
              const Text('暂无收货地址'),
              const SizedBox(height: 16),
              OutlinedButton(
                key: const Key('address-empty-add'),
                onPressed: () => _openEdit(),
                child: const Text('新增地址'),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      key: const Key('address-list'),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      itemCount: _addresses.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _buildCard(theme, _addresses[index]),
    );
  }

  Widget _buildCard(ThemeData theme, Address address) {
    final selected = widget.selectionMode && widget.selectedAddressId == address.id;
    final busy = _busyId == address.id;
    return Material(
      key: Key('address-item-${address.id}'),
      color: selected
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.45)
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: widget.selectionMode
            ? () => Navigator.of(context).pop<Address>(address)
            : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : const Color(0x14000000),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (selected)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.check_circle,
                        key: Key('address-selected-${address.id}'),
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      address.recipient,
                      key: Key('address-recipient-${address.id}'),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    address.phone,
                    key: Key('address-phone-${address.id}'),
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (address.isDefault) ...[
                    const SizedBox(width: 8),
                    Container(
                      key: Key('address-default-badge-${address.id}'),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('默认', style: theme.textTheme.labelSmall),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                address.fullAddress,
                key: Key('address-detail-${address.id}'),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (widget.selectionMode)
                    FilledButton.tonal(
                      key: Key('address-choose-${address.id}'),
                      onPressed: () => Navigator.of(context).pop<Address>(address),
                      child: const Text('选择'),
                    ),
                  if (!address.isDefault)
                    OutlinedButton(
                      key: Key('address-set-default-${address.id}'),
                      onPressed: busy ? null : () => _setDefault(address),
                      child: const Text('设为默认'),
                    ),
                  OutlinedButton(
                    key: Key('address-edit-${address.id}'),
                    onPressed: busy ? null : () => _openEdit(address),
                    child: const Text('编辑'),
                  ),
                  TextButton(
                    key: Key('address-delete-${address.id}'),
                    onPressed: busy ? null : () => _delete(address),
                    child: const Text('删除'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddressEditPage extends StatefulWidget {
  const AddressEditPage({
    super.key,
    required this.repository,
    this.address,
  });

  final AddressRepository repository;
  final Address? address;

  @override
  State<AddressEditPage> createState() => _AddressEditPageState();
}

class _AddressEditPageState extends State<AddressEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _recipientController;
  late final TextEditingController _phoneController;
  late final TextEditingController _provinceController;
  late final TextEditingController _cityController;
  late final TextEditingController _districtController;
  late final TextEditingController _detailController;
  bool _isDefault = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _recipientController = TextEditingController(text: address?.recipient ?? '');
    _phoneController = TextEditingController(text: address?.phone ?? '');
    _provinceController = TextEditingController(text: address?.province ?? '');
    _cityController = TextEditingController(text: address?.city ?? '');
    _districtController = TextEditingController(text: address?.district ?? '');
    _detailController = TextEditingController(text: address?.detailAddress ?? '');
    _isDefault = address?.isDefault ?? false;
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _phoneController.dispose();
    _provinceController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _detailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate() || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final draft = AddressDraft(
      recipient: _recipientController.text.trim(),
      phone: _phoneController.text.trim(),
      province: _provinceController.text.trim(),
      city: _cityController.text.trim(),
      district: _districtController.text.trim(),
      detailAddress: _detailController.text.trim(),
      isDefault: _isDefault,
    );
    try {
      final existing = widget.address;
      if (existing == null) {
        await widget.repository.createAddress(draft);
      } else {
        await widget.repository.updateAddress(existing.id, draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException ? error.message : '保存地址失败';
      });
    }
  }

  String? _required(String? value, String label) {
    if ((value ?? '').trim().isEmpty) return '请输入$label';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.address != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? '编辑地址' : '新增地址')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('address-recipient'),
                  controller: _recipientController,
                  decoration: const InputDecoration(labelText: '收货人'),
                  validator: (value) => _required(value, '收货人'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('address-phone'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: '手机号码'),
                  validator: (value) {
                    final phone = (value ?? '').trim();
                    if (phone.isEmpty) return '请输入手机号码';
                    if (!RegExp(r'^1[3-9]\d{9}$').hasMatch(phone)) {
                      return '请输入 11 位有效手机号码';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('address-province'),
                        controller: _provinceController,
                        decoration: const InputDecoration(labelText: '省'),
                        validator: (value) => _required(value, '省'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: const Key('address-city'),
                        controller: _cityController,
                        decoration: const InputDecoration(labelText: '市'),
                        validator: (value) => _required(value, '市'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: const Key('address-district'),
                        controller: _districtController,
                        decoration: const InputDecoration(labelText: '区/县'),
                        validator: (value) => _required(value, '区/县'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('address-detail'),
                  controller: _detailController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: '详细地址'),
                  validator: (value) => _required(value, '详细地址'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  key: const Key('address-default-switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('设为默认地址'),
                  value: _isDefault,
                  onChanged: (value) => setState(() => _isDefault = value),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      _error!,
                      key: const Key('address-form-error'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const Key('address-save'),
                  onPressed: _saving ? null : _save,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('保存地址'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
