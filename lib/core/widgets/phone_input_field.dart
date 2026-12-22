import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_mobile_app/core/l10n/app_l10n.dart';
import 'package:hotel_mobile_app/core/theme/app_colors.dart';
import 'package:hotel_mobile_app/core/utils/form_validators.dart';

/// Paired Google-style searchable country-code picker and 10-digit local phone input.
class PhoneInputField extends StatefulWidget {
  const PhoneInputField({
    required this.controller,
    required this.countryCode,
    required this.onCountryCodeChanged,
    required this.labelText,
    this.fieldKey,
    this.countryCodeKey,
    this.hintText = '0987612345',
    this.enabled = true,
    this.required = true,
    this.textInputAction,
    this.iconColor = AppColors.goldDark,
    super.key,
  });

  final TextEditingController controller;
  final String countryCode;
  final ValueChanged<String> onCountryCodeChanged;
  final String labelText;
  final Key? fieldKey;
  final Key? countryCodeKey;
  final String hintText;
  final bool enabled;
  final bool required;
  final TextInputAction? textInputAction;
  final Color iconColor;

  @override
  State<PhoneInputField> createState() => _PhoneInputFieldState();
}

class _PhoneInputFieldState extends State<PhoneInputField> {
  late String _selectedIso;

  @override
  void initState() {
    super.initState();
    _selectedIso = findCountryByDialCode(
      widget.countryCode,
      preferredIso: kDefaultPhoneCountryIso,
    ).iso;
  }

  @override
  void didUpdateWidget(covariant PhoneInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.countryCode != widget.countryCode) {
      _selectedIso = findCountryByDialCode(
        widget.countryCode,
        preferredIso: _selectedIso,
      ).iso;
    }
  }

  Future<void> _openCountryPicker() async {
    if (!widget.enabled) return;
    FocusScope.of(context).unfocus();
    final activeCountry = findCountryByDialCode(
      widget.countryCode,
      preferredIso: _selectedIso,
    );
    final selected = await showModalBottomSheet<CountryPhoneCode>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CountryCodePickerSheet(
        activeCountry: activeCountry,
      ),
    );
    if (!mounted || selected == null) return;
    setState(() => _selectedIso = selected.iso);
    widget.onCountryCodeChanged(selected.code);
  }

  @override
  Widget build(BuildContext context) {
    final activeCountry = findCountryByDialCode(
      widget.countryCode,
      preferredIso: _selectedIso,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          height: 48,
          child: Material(
            color: widget.enabled
                ? AppColors.surface
                : AppColors.surfaceRecessed,
            borderRadius: BorderRadius.circular(AppColors.radiusControl),
            child: InkWell(
              key: widget.countryCodeKey,
              onTap: widget.enabled ? _openCountryPicker : null,
              borderRadius: BorderRadius.circular(AppColors.radiusControl),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            activeCountry.flag,
                            style: const TextStyle(fontSize: 18, height: 1),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              activeCountry.code,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: widget.enabled
                                    ? AppColors.onSurface
                                    : AppColors.onSurfaceSubtle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: widget.enabled
                          ? AppColors.onSurfaceMuted
                          : AppColors.onSurfaceSubtle,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextFormField(
            key: widget.fieldKey,
            controller: widget.controller,
            enabled: widget.enabled,
            maxLength: 10,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: widget.textInputAction,
            decoration: InputDecoration(
              counterText: '',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 13,
              ),
              labelText: widget.labelText,
              hintText: widget.hintText,
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              prefixIcon: Icon(
                Icons.phone_outlined,
                size: 18,
                color: widget.iconColor,
              ),
            ),
            validator: (value) => FormValidators.validateVnPhone(
              value,
              required: widget.required,
              countryCode: widget.countryCode,
              isEn: context.isEn,
            ),
          ),
        ),
      ],
    );
  }
}

class _CountryCodePickerSheet extends StatefulWidget {
  const _CountryCodePickerSheet({required this.activeCountry});

  final CountryPhoneCode activeCountry;

  @override
  State<_CountryCodePickerSheet> createState() =>
      _CountryCodePickerSheetState();
}

class _CountryCodePickerSheetState extends State<_CountryCodePickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CountryPhoneCode> get _popularCountries => kPopularCountryIsos
      .map(
        (iso) => kCountryPhoneCodes.firstWhere((c) => c.iso == iso),
      )
      .toList(growable: false);

  Widget _buildCountryTile(CountryPhoneCode item) {
    final isSelected = widget.activeCountry.iso.isNotEmpty
        ? (item.iso == widget.activeCountry.iso &&
            item.code == widget.activeCountry.code)
        : item.code == widget.activeCountry.code;
    final displayName = context.isEn ? item.nameEn : item.nameVi;

    return InkWell(
      onTap: () => Navigator.of(context).pop(item),
      child: Container(
        color: isSelected
            ? AppColors.primarySoft.withValues(alpha: 0.7)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Text(
              item.flag,
              style: const TextStyle(fontSize: 22, height: 1),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              item.code,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceMuted,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 20,
              child: isSelected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.primary,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: AppColors.onSurfaceSubtle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = _query.trim();
    final isSearching = trimmed.isNotEmpty;
    final filtered = filterCountryPhoneCodes(trimmed);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return FractionallySizedBox(
      heightFactor: 0.78,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('Chọn mã quốc gia', 'Select country code'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Đóng', 'Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _searchController,
                autofocus: false,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: context.tr(
                    'Tìm quốc gia hoặc mã vùng...',
                    'Search country or dial code...',
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: isSearching
                  ? (filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              context.tr(
                                'Không tìm thấy quốc gia phù hợp',
                                'No matching country found',
                              ),
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.onSurfaceSubtle,
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (_, idx) =>
                              _buildCountryTile(filtered[idx]),
                        ))
                  : ListView(
                      children: [
                        _buildSectionHeader(
                          context.tr('Phổ biến', 'Popular'),
                        ),
                        for (final item in _popularCountries)
                          _buildCountryTile(item),
                        const Divider(height: 12),
                        _buildSectionHeader(
                          context.tr(
                            'Tất cả quốc gia (${kCountryPhoneCodes.length})',
                            'All countries (${kCountryPhoneCodes.length})',
                          ),
                        ),
                        for (final item in kCountryPhoneCodes)
                          _buildCountryTile(item),
                        const SizedBox(height: 12),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
