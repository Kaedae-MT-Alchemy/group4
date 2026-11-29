import 'package:flutter/material.dart';

import '../store/product_models.dart';
import '../store/store_service.dart';
import '../store/store_ui.dart';
import '../theme/app_theme.dart';

const _iconKeys = ['groups', 'psychology', 'handshake', 'book', 'video', 'cards', 'kit'];
const _suggestedCategories = ['Leadership', 'Personal Growth', 'Team Development'];

/// Product and inventory management (brief 4.32): add, edit, price, stock,
/// digital/physical, download file name, publish/unpublish, delete.
class AdminProductsTab extends StatefulWidget {
  const AdminProductsTab({super.key});

  @override
  State<AdminProductsTab> createState() => _AdminProductsTabState();
}

class _AdminProductsTabState extends State<AdminProductsTab> {
  late final Stream<List<Product>> _products;
  bool _seeding = false;

  @override
  void initState() {
    super.initState();
    _products = StoreService.instance.allProducts();
  }

  void _snack(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _run(Future<void> Function() action, String ok) async {
    try {
      await action();
      _snack(ok);
    } catch (e) {
      debugPrint('Product action failed: $e');
      _snack('That did not work. Check the Firestore rules.');
    }
  }

  Future<void> _delete(Product p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this product?'),
        content: Text(
            '"${p.name}" will be removed from the store. Past orders keep their record.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) {
      await _run(() => StoreService.instance.deleteProduct(p.id), 'Product deleted.');
    }
  }

  Future<void> _loadSamples() async {
    setState(() => _seeding = true);
    await _run(StoreService.instance.loadSampleProducts, 'Sample products loaded.');
    if (mounted) setState(() => _seeding = false);
  }

  Future<void> _form([Product? existing]) async {
    final key = GlobalKey<FormState>();
    final name = TextEditingController(text: existing?.name ?? '');
    final category = TextEditingController(text: existing?.category ?? '');
    final price = TextEditingController(text: existing == null ? '' : '${existing.price}');
    final description = TextEditingController(text: existing?.description ?? '');
    final stock = TextEditingController(text: '${existing?.stock ?? 0}');
    final weight = TextEditingController(text: '${existing?.weightKg ?? 0}');
    final access = TextEditingController(text: existing?.accessInstructions ?? '');
    final fileName = TextEditingController(text: existing?.fileName ?? '');
    var type = existing?.type ?? 'Digital';
    var iconKey = _iconKeys.contains(existing?.iconKey) ? existing!.iconKey : 'book';
    var status = existing?.status ?? 'draft';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final physical = type == 'Physical';
          InputDecoration dec(String l) => InputDecoration(labelText: l);

          return AlertDialog(
            title: Text(existing == null ? 'Add product' : 'Edit product'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Form(
                  key: key,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: name,
                        decoration: dec('Product name'),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'Digital', label: Text('Digital'),
                              icon: Icon(Icons.cloud_download_outlined)),
                          ButtonSegment(value: 'Physical', label: Text('Physical'),
                              icon: Icon(Icons.local_shipping_outlined)),
                        ],
                        selected: {type},
                        onSelectionChanged: (s) => setLocal(() => type = s.first),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: category,
                        decoration: dec('Category'),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final c in _suggestedCategories)
                            ActionChip(
                              label: Text(c, style: const TextStyle(fontSize: 12)),
                              onPressed: () => setLocal(() => category.text = c),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: price,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: dec('Price (RM)'),
                        validator: (v) =>
                            double.tryParse((v ?? '').trim()) == null ? 'Enter a number' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: description,
                        minLines: 2,
                        maxLines: 5,
                        decoration: dec('Description'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: iconKey,
                        decoration: dec('Icon'),
                        items: [
                          for (final k in _iconKeys)
                            DropdownMenuItem(value: k, child: Text(k)),
                        ],
                        onChanged: (v) => setLocal(() => iconKey = v ?? iconKey),
                      ),
                      const SizedBox(height: 12),
                      if (physical) ...[
                        TextFormField(
                          controller: stock,
                          keyboardType: TextInputType.number,
                          decoration: dec('Stock quantity'),
                          validator: (v) =>
                              int.tryParse((v ?? '').trim()) == null ? 'Enter a whole number' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: weight,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: dec('Weight (kg)'),
                        ),
                      ] else ...[
                        TextFormField(
                          controller: fileName,
                          decoration: dec('Download file name (e.g. Workbook.pdf)'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: access,
                          minLines: 2,
                          maxLines: 4,
                          decoration: dec('Access instructions for the buyer'),
                        ),
                      ],
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: dec('Status'),
                        items: const [
                          DropdownMenuItem(value: 'draft', child: Text('Draft (hidden)')),
                          DropdownMenuItem(value: 'published', child: Text('Published')),
                          DropdownMenuItem(value: 'archived', child: Text('Archived')),
                        ],
                        onChanged: (v) => setLocal(() => status = v ?? status),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  if (key.currentState!.validate()) Navigator.pop(ctx, true);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true) {
      final isPhysical = type == 'Physical';
      final slug = name.text
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      final product = Product(
        id: existing?.id ?? '${slug.isEmpty ? 'product' : slug}-${DateTime.now().millisecondsSinceEpoch % 100000}',
        name: name.text.trim(),
        category: category.text.trim(),
        type: type,
        price: double.parse(price.text.trim()),
        description: description.text.trim(),
        iconKey: iconKey,
        status: status,
        stock: isPhysical ? (int.tryParse(stock.text.trim()) ?? 0) : 0,
        weightKg: isPhysical ? (double.tryParse(weight.text.trim()) ?? 0) : 0,
        accessInstructions: isPhysical ? '' : access.text.trim(),
        fileName: isPhysical ? '' : fileName.text.trim(),
      );
      await _run(() => StoreService.instance.saveProduct(product),
          existing == null ? 'Product added.' : 'Product saved.');
    }
    for (final c in [name, category, price, description, stock, weight, access, fileName]) {
      c.dispose();
    }
  }

  Future<void> _quickStock(Product p) async {
    final c = TextEditingController(text: '${p.stock}');
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Stock: ${p.name}'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Quantity in stock'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text.trim())),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    c.dispose();
    if (value != null && value >= 0) {
      await _run(() => StoreService.instance.setStock(p.id, value), 'Stock updated.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Product>>(
      stream: _products,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return const Text('Products could not be loaded. Are the rules published?');
        }
        final products = snap.data ?? const <Product>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${products.length} products',
                    style: const TextStyle(
                        color: AppTheme.deepBlue,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                ElevatedButton.icon(
                  onPressed: () => _form(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add product'),
                ),
                OutlinedButton.icon(
                  onPressed: _seeding ? null : _loadSamples,
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(_seeding ? 'Loading…' : 'Load sample products'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (products.isEmpty)
              const Text('No products yet. Add one, or load the samples.')
            else
              for (final p in products)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE4E0E9)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.purple.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(p.icon, color: AppTheme.purple),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: const TextStyle(
                                    color: AppTheme.deepBlue,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16)),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TypeBadge(p.type),
                                Text(
                                  '${p.category} · ${money(p.price)}${p.isPhysical ? ' · stock ${p.stock}' : ''}',
                                  style: const TextStyle(
                                      color: AppTheme.greyText, fontSize: 12),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Text(
                        p.status[0].toUpperCase() + p.status.substring(1),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          switch (v) {
                            case 'edit':
                              _form(p);
                              break;
                            case 'stock':
                              _quickStock(p);
                              break;
                            case 'publish':
                              _run(() => StoreService.instance.setProductStatus(p.id, 'published'),
                                  'Product published.');
                              break;
                            case 'unpublish':
                              _run(() => StoreService.instance.setProductStatus(p.id, 'draft'),
                                  'Product moved to draft.');
                              break;
                            case 'delete':
                              _delete(p);
                              break;
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          if (p.isPhysical)
                            const PopupMenuItem(value: 'stock', child: Text('Update stock')),
                          if (p.status != 'published')
                            const PopupMenuItem(value: 'publish', child: Text('Publish')),
                          if (p.status == 'published')
                            const PopupMenuItem(value: 'unpublish', child: Text('Unpublish (draft)')),
                          const PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ],
                  ),
                ),
          ],
        );
      },
    );
  }
}
