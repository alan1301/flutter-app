import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/widgets/luxury_button.dart';
import 'package:hotel_mobile_app/core/widgets/toast_helper.dart';
import 'package:hotel_mobile_app/features/rooms/rooms_provider.dart';
import 'package:hotel_mobile_app/models/room_model.dart';

/// Opens a modal bottom sheet for creating or editing a hotel room (`NewRoomModal`).
Future<RoomModel?> showCreateRoomSheet(
  BuildContext context, {
  RoomModel? roomToEdit,
}) {
  return showModalBottomSheet<RoomModel>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => CreateRoomSheet(roomToEdit: roomToEdit),
  );
}

/// Form bottom sheet for adding or editing a room (`POST /public/rooms`).
class CreateRoomSheet extends ConsumerStatefulWidget {
  const CreateRoomSheet({this.roomToEdit, super.key});

  final RoomModel? roomToEdit;

  @override
  ConsumerState<CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends ConsumerState<CreateRoomSheet> {
  static const List<({String value, String label})> _roomTypeOptions = [
    (value: RoomFilterType.standard, label: 'Standard Deluxe'),
    (value: RoomFilterType.superior, label: 'Superior Ocean'),
    (value: RoomFilterType.suite, label: 'Executive Suite'),
    (value: RoomFilterType.villa, label: 'Presidential Villa'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _idController = TextEditingController();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _maxGuestsController = TextEditingController(text: '2');
  final _bedsController = TextEditingController();
  final _viewController = TextEditingController();
  final _sizeController = TextEditingController();
  final _imageController = TextEditingController();

  String _selectedType = RoomFilterType.standard;
  bool _isSubmitting = false;

  bool get _isEditing => widget.roomToEdit != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.roomToEdit;
    if (edit != null) {
      _idController.text = edit.id;
      _nameController.text = edit.name;
      _priceController.text = edit.price > 0 ? edit.price.round().toString() : '';
      _maxGuestsController.text = (edit.maxGuests > 0 ? edit.maxGuests : 2).toString();
      _bedsController.text = edit.beds ?? '';
      _viewController.text = edit.view ?? '';
      _sizeController.text = edit.size ?? '';
      _imageController.text = edit.image ?? '';
      final matched = _roomTypeOptions.any((o) => o.value == edit.type);
      _selectedType = matched ? edit.type : RoomFilterType.standard;
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _maxGuestsController.dispose();
    _bedsController.dispose();
    _viewController.dispose();
    _sizeController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final roomId = _idController.text.trim();
    final roomName = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final maxGuests = int.tryParse(_maxGuestsController.text.trim()) ?? 2;
    final beds = _bedsController.text.trim();
    final view = _viewController.text.trim();
    final size = _sizeController.text.trim();
    final imageUrl = _imageController.text.trim();

    final edit = widget.roomToEdit;
    final roomPayload = RoomModel(
      id: roomId,
      name: roomName,
      type: _selectedType,
      price: price,
      status: edit?.status ?? RoomStatus.available,
      currentGuest: edit?.currentGuest,
      image: imageUrl.isNotEmpty ? imageUrl : null,
      beds: beds.isNotEmpty ? beds : null,
      view: view.isNotEmpty ? view : null,
      size: size.isNotEmpty ? size : null,
      maxGuests: maxGuests > 0 ? maxGuests : 2,
    );

    setState(() => _isSubmitting = true);
    final saved = await ref.read(roomsProvider.notifier).saveRoom(roomPayload);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (saved != null) {
      ToastHelper.success(
        context,
        _isEditing
            ? 'Đã cập nhật Phòng ${saved.id} (${saved.name}).'
            : 'Đã kích hoạt Phòng ${saved.id} (${saved.name}) trên toàn hệ thống.',
        title: _isEditing ? 'Cập nhật phòng thành công' : 'Thêm phòng thành công',
      );
      Navigator.of(context).pop(saved);
    } else {
      final err = ref.read(roomsProvider).errorMessage ??
          (_isEditing
              ? 'Không thể cập nhật phòng lúc này.'
              : 'Không thể tạo phòng mới lúc này.');
      ToastHelper.error(
        context,
        err,
        title: _isEditing ? 'Lỗi cập nhật phòng' : 'Lỗi thêm phòng',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final existingRooms = ref.watch(roomsProvider.select((s) => s.rooms));

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderColor,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.navyDark,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.goldPrimary.withValues(alpha: 0.6),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add_home_work_rounded,
                      color: AppColors.goldPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing
                              ? 'Chỉnh Sửa Phòng ${widget.roomToEdit!.id}'
                              : 'Thêm Phòng Khách Sạn Mới',
                          style: const TextStyle(
                            color: AppColors.navyDark,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          _isEditing
                              ? 'Cập nhật thông tin & tiện nghi phòng'
                              : 'Kích hoạt phòng vào danh mục kinh doanh',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: TextFormField(
                      key: const Key('create_room_id_field'),
                      controller: _idController,
                      enabled: !_isSubmitting && !_isEditing,
                      decoration: const InputDecoration(
                        labelText: 'Số Phòng *',
                        hintText: 'VD: 501',
                        prefixIcon: Icon(
                          Icons.vpn_key_rounded,
                          color: AppColors.goldDark,
                        ),
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) {
                          return 'Nhập số phòng.';
                        }
                        if (!_isEditing) {
                          final duplicate = existingRooms.any(
                            (r) =>
                                r.id.trim().toLowerCase() ==
                                trimmed.toLowerCase(),
                          );
                          if (duplicate) {
                            return 'Phòng số $trimmed đã tồn tại.';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 6,
                    child: DropdownButtonFormField<String>(
                      key: const Key('create_room_type_field'),
                      initialValue: _selectedType,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Hạng Phòng *',
                        prefixIcon: Icon(
                          Icons.king_bed_rounded,
                          color: AppColors.goldDark,
                        ),
                      ),
                      items: _roomTypeOptions
                          .map(
                            (opt) => DropdownMenuItem<String>(
                              value: opt.value,
                              child: Text(
                                opt.label,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: _isSubmitting
                          ? null
                          : (val) {
                              if (val != null) {
                                setState(() => _selectedType = val);
                              }
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('create_room_name_field'),
                controller: _nameController,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Tên Phòng Hiển Thị *',
                  hintText: 'VD: Horizon Sunset Suite',
                  prefixIcon: Icon(
                    Icons.hotel_class_rounded,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tên phòng hiển thị.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: TextFormField(
                      key: const Key('create_room_price_field'),
                      controller: _priceController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Giá Mỗi Đêm (VNĐ) *',
                        hintText: 'VD: 2500000',
                        prefixIcon: Icon(
                          Icons.payments_outlined,
                          color: AppColors.goldDark,
                        ),
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Nhập giá phòng > 0.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: TextFormField(
                      key: const Key('create_room_max_guests_field'),
                      controller: _maxGuestsController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Khách Tối Đa',
                        prefixIcon: Icon(
                          Icons.group_outlined,
                          color: AppColors.goldDark,
                        ),
                      ),
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < 1) {
                          return 'Tối thiểu 1.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('create_room_size_field'),
                      controller: _sizeController,
                      enabled: !_isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Diện tích',
                        hintText: 'VD: 45 m²',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      key: const Key('create_room_beds_field'),
                      controller: _bedsController,
                      enabled: !_isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Loại giường',
                        hintText: 'VD: 1 King Bed',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('create_room_view_field'),
                controller: _viewController,
                enabled: !_isSubmitting,
                decoration: const InputDecoration(
                  labelText: 'Hướng nhìn (View)',
                  hintText: 'VD: Hướng biển trực diện',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('create_room_image_field'),
                controller: _imageController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Đường Dẫn Ảnh (URL)',
                  hintText: 'https://... (không bắt buộc)',
                  prefixIcon: Icon(
                    Icons.image_outlined,
                    color: AppColors.goldDark,
                  ),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) return null;
                  final lower = trimmed.toLowerCase();
                  if (!lower.startsWith('http://') &&
                      !lower.startsWith('https://')) {
                    return 'URL ảnh phải bắt đầu bằng http:// hoặc https://.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              LuxuryButton(
                key: const Key('create_room_submit_btn'),
                label: _isEditing
                    ? 'Lưu Thay Đổi Phòng'
                    : 'Thêm Phòng Vào Hệ Thống',
                icon: _isEditing ? Icons.save_outlined : Icons.add_rounded,
                variant: LuxuryButtonVariant.gold,
                isLoading: _isSubmitting,
                fullWidth: true,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
