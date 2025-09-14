import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddProductServicePage extends StatefulWidget {
  final String businessId;

  const AddProductServicePage({super.key, required this.businessId});

  @override
  State<AddProductServicePage> createState() => _AddProductServicePageState();
}

class _AddProductServicePageState extends State<AddProductServicePage> {
  final _supabase = Supabase.instance.client;
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  String? _type;

  void _addItem() async {
    if (_type == null ||
        _nameController.text.isEmpty ||
        _priceController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields and select a type'),
        ),
      );
      return;
    }

    try {
      await _supabase.from('products_services').insert({
        'business_id': widget.businessId,
        'name': _nameController.text,
        'price': double.parse(_priceController.text),
        'type': _type,
      });
      if (mounted) {
        Navigator.pop(context);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item added successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error adding item: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Product or Service'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            value: _type,
            hint: const Text('Select Type'),
            items: ['Product', 'Service'].map((String value) {
              return DropdownMenuItem<String>(value: value, child: Text(value));
            }).toList(),
            onChanged: (value) => setState(() => _type = value),
            decoration: const InputDecoration(labelText: 'Type'),
          ),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          TextField(
            controller: _priceController,
            decoration: const InputDecoration(labelText: 'Price'),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _addItem, child: const Text('Add')),
      ],
    );
  }
}
