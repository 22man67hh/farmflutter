import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_project/interceptor/api_client.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class CropCreatePage extends StatefulWidget {
  const CropCreatePage({super.key});

  @override
  State<CropCreatePage> createState() => _CropCreatePageState();
}

class _CropCreatePageState extends State<CropCreatePage> {
  final _formKey = GlobalKey<FormState>();
  final ApiClient _apiClient = ApiClient();

  // Controllers matching CreateCropDto
  final _nameController = TextEditingController();
  final _plantDateController = TextEditingController();
  final _harvestDateController = TextEditingController();
  final _quantityController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Exact enum values from backend CropType
  static const List<String> _cropTypes = [
    'WHEAT',
    'RICE',
    'FLOUR',
    'CORN',
    'VEGETABLE',
    'FRUIT',
    'PULSES',
    'COTTON',
    'OTHER',
  ];

  static const List<String> _units = [
    'gm',
    'kg',
    'quintal',
    'ton',
    'ropani',
    'acres',
    'bigha',
    'kattha',
  ];

  String? _selectedCropType;
  String _selectedUnit = 'kg';
  DateTime? _plantDate;
  DateTime? _harvestDate;
  File? _selectedImage;
  bool _isSubmitting = false;

  static const Color _primaryGreen = Color(0xFF2E7D32);
  static const Color _inputFill = Color(0xFFF9FAFB);
  static const Color _borderColor = Color(0xFFE5E7EB);

  @override
  void dispose() {
    _nameController.dispose();
    _plantDateController.dispose();
    _harvestDateController.dispose();
    _quantityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isPlanting}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isPlanting
          ? (_plantDate ?? now)
          : (_harvestDate ?? _plantDate ?? now),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: _primaryGreen),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final formatted = DateFormat('yyyy-MM-dd').format(picked);
        if (isPlanting) {
          _plantDate = picked;
          _plantDateController.text = formatted;
        } else {
          _harvestDate = picked;
          _harvestDateController.text = formatted;
        }
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null) {
      setState(() {
        _selectedImage = File(file.path);
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final qtyText = _quantityController.text.trim();
      final int? parsedQty = qtyText.isNotEmpty ? int.tryParse(qtyText) : null;

      // Exact payload keys expected by CreateCropDto
      final Map<String, dynamic> payload = {
        'name': _nameController.text.trim(),
        'cropType': _selectedCropType!,
        'plantDate': _plantDate!.toIso8601String(),
        if (_harvestDate != null)
          'harvestDate': _harvestDate!.toIso8601String(),
        if (parsedQty != null) 'quantity': parsedQty,
        'unit': _selectedUnit,
        'description': _descriptionController.text.trim(),
        if (_selectedImage != null)
          'image': await MultipartFile.fromFile(
            _selectedImage!.path,
            filename: _selectedImage!.path.split('/').last,
          ),
      };

      // Use FormData if uploading an image, or JSON Map if no image
      final dynamic requestData = _selectedImage != null
          ? FormData.fromMap(payload)
          : payload;

      await _apiClient.dio.post('/crops', data: requestData);

      if (!mounted) return;
      Navigator.pop(context, true);
    } on DioException catch (e) {
      if (!mounted) return;
      final rawMsg = e.response?.data?['message'];
      print(rawMsg);
      final errorMsg = rawMsg is List
          ? rawMsg.join(', ')
          : (rawMsg?.toString() ?? 'Failed to save crop');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String _formatCropTypeLabel(String enumVal) {
    return enumVal[0] + enumVal.substring(1).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Top Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: _borderColor),
                      ),
                      child: const Icon(
                        Icons.chevron_left,
                        color: Colors.black87,
                        size: 22,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      "Add Crop Log",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                  ),
                  const SizedBox(width: 38),
                ],
              ),
            ),

            // 2. Scrollable Form Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // name *
                      _buildLabel("Crop Name", isRequired: true),
                      TextFormField(
                        controller: _nameController,
                        decoration: _inputDecoration(hint: "e.g. Field B - Corn"),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? "Name is required" : null,
                      ),
                      const SizedBox(height: 16),

                      // cropType *
                      _buildLabel("Crop Type", isRequired: true),
                      DropdownButtonFormField<String>(
                        value: _selectedCropType,
                        icon: const Icon(Icons.keyboard_arrow_down),
                        decoration: _inputDecoration(hint: "Select Crop Type"),
                        items: _cropTypes
                            .map((type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(_formatCropTypeLabel(type)),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedCropType = v),
                        validator: (v) => v == null ? "Crop type is required" : null,
                      ),
                      const SizedBox(height: 16),

                      // plantDate * | harvestDate (optional)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel("Planting Date", isRequired: true),
                                TextFormField(
                                  controller: _plantDateController,
                                  readOnly: true,
                                  onTap: () => _pickDate(isPlanting: true),
                                  decoration: _inputDecoration(
                                    hint: "YYYY-MM-DD",
                                    prefixIcon: const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 18,
                                      color: _primaryGreen,
                                    ),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.isEmpty) ? "Required" : null,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel("Est. Harvest Date"),
                                TextFormField(
                                  controller: _harvestDateController,
                                  readOnly: true,
                                  onTap: () => _pickDate(isPlanting: false),
                                  decoration: _inputDecoration(
                                    hint: "YYYY-MM-DD",
                                    prefixIcon: const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 18,
                                      color: _primaryGreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // quantity (optional positive int) | unit *
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel("Quantity / Area"),
                                TextFormField(
                                  controller: _quantityController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly, // Enforces @IsInt()
                                  ],
                                  decoration: _inputDecoration(hint: "e.g. 100"),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) return null; // Optional
                                    final parsed = int.tryParse(v.trim());
                                    if (parsed == null || parsed <= 0) {
                                      return "Must be > 0"; // Enforces @IsPositive()
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel("Unit", isRequired: true),
                                DropdownButtonFormField<String>(
                                  value: _selectedUnit,
                                  icon: const Icon(Icons.keyboard_arrow_down),
                                  decoration: _inputDecoration(),
                                  items: _units
                                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) setState(() => _selectedUnit = v);
                                  },
                                  validator: (v) =>
                                      (v == null || v.isEmpty) ? "Required" : null,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // description * (required in CreateCropDto)
                      _buildLabel("Description / Notes", isRequired: true),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: _inputDecoration(
                          hint: "Organic rice cultivated on my farm...",
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? "Description is required"
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // image (optional file upload)
                      _buildLabel("Crop Photo (Optional)"),
                      InkWell(
                        onTap: _pickImage,
                        borderRadius: BorderRadius.circular(12),
                        child: CustomPaint(
                          painter: _DashedBorderPainter(
                            color: const Color(0xFFD1D5DB),
                            radius: 12,
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                            decoration: BoxDecoration(
                              color: _inputFill,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: _selectedImage != null
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.check_circle, color: _primaryGreen),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          _selectedImage!.path.split('/').last,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: _primaryGreen,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                                        onPressed: () => setState(() => _selectedImage = null),
                                      ),
                                    ],
                                  )
                                : const Column(
                                    children: [
                                      Icon(
                                        Icons.camera_alt_outlined,
                                        color: _primaryGreen,
                                        size: 28,
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        "Add Photo / Document",
                                        style: TextStyle(
                                          color: _primaryGreen,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        "Max size 5MB (PNG, JPG)",
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      // 3. Sticky Footer Actions
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _borderColor, width: 0.8)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Save Crop Log",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF4B5563),
                    side: const BorderSide(color: _borderColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
          children: isRequired
              ? const [
                  TextSpan(
                    text: " *",
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ]
              : [],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: _inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _primaryGreen, width: 1.5),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
      );

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}