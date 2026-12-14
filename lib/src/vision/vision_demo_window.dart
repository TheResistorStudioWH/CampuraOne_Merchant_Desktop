import '../../l10n/ui_strings.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'vision_demo_model.dart';

class VisionDemoApp extends StatelessWidget {
  const VisionDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFFDB6B24);
    ThemeData theme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: brightness,
      ),
    );

    return MaterialApp(
      onGenerateTitle: (context) =>
          UiStrings.of(context)!.campuraOneMerchantVision,
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: ThemeMode.system,
      supportedLocales: UiStrings.supportedLocales,
      localizationsDelegates: UiStrings.localizationsDelegates,
      localeListResolutionCallback: resolveUiLocale,
      home: const VisionDemoWindow(),
    );
  }
}

class VisionDemoWindow extends StatefulWidget {
  const VisionDemoWindow({super.key});

  @override
  State<VisionDemoWindow> createState() => _VisionDemoWindowState();
}

class _VisionDemoWindowState extends State<VisionDemoWindow> {
  VisionDemoModel _model = const VisionDemoModel();
  DateTime? _lastAdjusted;

  Future<void> _editCount({required bool people}) async {
    final label = people ? uiStrings.peopleInStore : uiStrings.onlineOrders;
    final initial = people ? _model.peopleInStore : _model.onlineOrders;
    final value = await _showNumberDialog(
      label,
      initial.toString(),
      unit: people ? uiStrings.people : uiStrings.orders,
    );
    if (!mounted || value == null) return;
    final parsed = int.tryParse(value);
    if (parsed == null) return;
    setState(() {
      _model = people
          ? _model.copyWith(peopleInStore: parsed)
          : _model.copyWith(onlineOrders: parsed);
      _lastAdjusted = DateTime.now();
    });
  }

  Future<void> _editMinutes() async {
    final value = await _showNumberDialog(
      uiStrings.minutesPerOrder,
      _model.minutesPerOrder.toString(),
      unit: 'min',
      decimal: true,
    );
    if (!mounted || value == null) return;
    final parsed = double.tryParse(value);
    if (parsed == null) return;
    setState(() {
      _model = _model.copyWith(minutesPerOrder: parsed);
      _lastAdjusted = DateTime.now();
    });
  }

  Future<String?> _showNumberDialog(
    String label,
    String initial, {
    required String unit,
    bool decimal = false,
  }) async {
    final formKey = GlobalKey<FormState>();
    String? enteredValue;
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        void save() {
          if (formKey.currentState?.validate() == true) {
            formKey.currentState!.save();
            Navigator.of(dialogContext).pop(enteredValue?.trim());
          }
        }

        return AlertDialog(
          title: Text(uiStrings.edit((label).toString())),
          content: SizedBox(
            width: 320,
            child: Form(
              key: formKey,
              child: TextFormField(
                key: const Key('vision-manual-input'),
                autofocus: true,
                initialValue: initial,
                keyboardType: TextInputType.numberWithOptions(decimal: decimal),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    decimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: label,
                  suffixText: unit,
                  helperText: decimal
                      ? uiStrings.minutesUpToTwoDecimalPlaces
                      : uiStrings.allowedRange,
                ),
                validator: (raw) {
                  final value = raw?.trim() ?? '';
                  if (decimal) {
                    final parsed = double.tryParse(value);
                    if (parsed == null ||
                        !parsed.isFinite ||
                        parsed < 0.1 ||
                        parsed > 60 ||
                        !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) {
                      return uiStrings.enterMinutesWithUpToTwo;
                    }
                  } else {
                    final parsed = int.tryParse(value);
                    if (parsed == null || parsed < 0 || parsed > 999) {
                      return uiStrings.enterAWholeNumberFromTo;
                    }
                  }
                  return null;
                },
                onSaved: (value) => enteredValue = value,
                onFieldSubmitted: (_) => save(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(uiStrings.cancel),
            ),
            FilledButton(onPressed: save, child: Text(uiStrings.apply)),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(UiStrings.of(context)!.vision),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() {
              _model = const VisionDemoModel();
              _lastAdjusted = null;
            }),
            icon: const Icon(Icons.restart_alt_rounded),
            label: Text(UiStrings.of(context)!.resetData),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth = (constraints.maxWidth - 48).clamp(0.0, 1100.0);
          final columns = contentWidth >= 520 ? 3 : 1;
          final cardWidth = columns == 3
              ? (contentWidth - 24) / 3
              : contentWidth;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text(
                          UiStrings.of(context)!.storeView,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Chip(
                          avatar: const Icon(Icons.science_outlined, size: 18),
                          label: Text(UiStrings.of(context)!.demoImage),
                          backgroundColor: scheme.tertiaryContainer,
                          side: BorderSide.none,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      UiStrings.of(context)!.theImageAndNumbersAreFor,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _CameraPreview(height: contentWidth >= 720 ? 280 : 220),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _MetricCard(
                          width: cardWidth,
                          label: UiStrings.of(context)!.peopleInStore,
                          editID: 'people',
                          value: '${_model.peopleInStore}',
                          unit: UiStrings.of(context)!.people,
                          icon: Icons.groups_2_outlined,
                          onEdit: () => _editCount(people: true),
                        ),
                        _MetricCard(
                          width: cardWidth,
                          label: UiStrings.of(context)!.onlineOrders,
                          editID: 'orders',
                          value: '${_model.onlineOrders}',
                          unit: UiStrings.of(context)!.orders,
                          icon: Icons.receipt_long_outlined,
                          onEdit: () => _editCount(people: false),
                        ),
                        _MetricCard(
                          width: cardWidth,
                          label: UiStrings.of(context)!.timePerOrder,
                          editID: 'minutes',
                          value: '${_model.minutesPerOrder}',
                          unit: 'min',
                          icon: Icons.timer_outlined,
                          onEdit: _editMinutes,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Card.filled(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              UiStrings.of(context)!.estimatedWait,
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              UiStrings.of(context)!.aboutMin(
                                (_model.displayedWaitMinutes).toString(),
                              ),
                              key: const Key('vision-wait-estimate'),
                              style: textTheme.headlineMedium?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _model.demoWaitMinutes != null
                                  ? UiStrings.of(context)!
                                        .theDemoStartsWithAPreset
                                  : UiStrings.of(context)!
                                        .basedOnPendingOnlineOrdersMin(
                                          (_model.onlineOrders).toString(),
                                          (_model.minutesPerOrder).toString(),
                                        ),
                              style: textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (_lastAdjusted != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                UiStrings.of(context)!.manuallyUpdatedAt(
                                  (TimeOfDay.fromDateTime(_lastAdjusted!)
                                          .format(context))
                                      .toString(),
                                ),
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CameraPreview extends StatelessWidget {
  const _CameraPreview({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('vision-camera-preview'),
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF18201D),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/demo/images/merchant-camera-students-v2.png',
              fit: BoxFit.contain,
              semanticLabel: UiStrings.of(context)!
                  .demoStoreSceneWithThreeStudents,
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            child: Chip(
              avatar: const Icon(Icons.image_outlined, size: 18),
              label: Text(UiStrings.of(context)!.camDemoImage),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.editID,
    required this.value,
    required this.unit,
    required this.icon,
    required this.onEdit,
  });

  final double width;
  final String label;
  final String editID;
  final String value;
  final String unit;
  final IconData icon;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final compact = width < 220;
    final adjustButton = TextButton(
      key: Key('vision-edit-$editID'),
      onPressed: onEdit,
      style: compact
          ? TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            )
          : null,
      child: Text(UiStrings.of(context)!.adjustManually),
    );
    return SizedBox(
      width: width,
      child: Card.outlined(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(unit),
                    ),
                  ),
                  if (!compact) ...[
                    const Spacer(),
                    Flexible(flex: 2, child: adjustButton),
                  ],
                ],
              ),
              if (compact)
                Align(alignment: Alignment.centerRight, child: adjustButton),
            ],
          ),
        ),
      ),
    );
  }
}
