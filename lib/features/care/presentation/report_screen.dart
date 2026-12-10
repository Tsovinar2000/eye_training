import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../core/l10n/strings.dart';
import '../../reports/data/doctor_report.dart';
import 'care_cubit.dart';
import 'care_screens.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  DateTimeRange? range;
  final notes = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CarePage(
    title: 'Doctor report',
    builder: (context, state) {
      final cubit = context.read<CareCubit>();
      final today = tz.TZDateTime.from(cubit.clock(), cubit.zone);
      range ??= DateTimeRange(
        start: DateTime(today.year, today.month, today.day - 6),
        end: DateTime(today.year, today.month, today.day),
      );
      final formatter = DateFormat.yMMMd(
        Localizations.localeOf(context).languageCode,
      );
      return [
        const LText('Self-reported symptoms, not a diagnosis.'),
        const SizedBox(height: 16),
        Text(
          '${formatter.format(range!.start)} - ${formatter.format(range!.end)}',
        ),
        OutlinedButton(
          onPressed: busy
              ? null
              : () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    initialDateRange: range,
                    firstDate: DateTime(today.year - 1, today.month, today.day),
                    lastDate: DateTime(today.year, today.month, today.day),
                  );
                  if (picked != null && mounted) setState(() => range = picked);
                },
          child: const LText('Select reporting period'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: notes,
          maxLength: 2000,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: tr(context, 'Notes for the ophthalmologist'),
          ),
        ),
        const SizedBox(height: 16),
        const LText(
          'Export creates a separate sensitive document. Choose carefully where you share or save it.',
        ),
        const SizedBox(height: 16),
        if (error != null) LText(error!),
        if (busy) const Center(child: CircularProgressIndicator()),
        FilledButton.icon(
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const LText('Preview / print / share PDF'),
          onPressed: busy
              ? null
              : () async {
                  setState(() {
                    busy = true;
                    error = null;
                  });
                  try {
                    final start = tz.TZDateTime(
                      cubit.zone,
                      range!.start.year,
                      range!.start.month,
                      range!.start.day,
                    );
                    final end = tz.TZDateTime(
                      cubit.zone,
                      range!.end.year,
                      range!.end.month,
                      range!.end.day,
                    );
                    final bytes = await DoctorReport().build(
                      data: state.data,
                      start: start,
                      end: end,
                      zone: cubit.zone,
                      now: cubit.clock(),
                      notes: notes.text,
                    );
                    if (!context.mounted) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const LText('Doctor report')),
                          body: PdfPreview(
                            build: (_) => bytes,
                            canChangeOrientation: false,
                            canChangePageFormat: false,
                            allowSharing: true,
                            allowPrinting: true,
                            pdfFileName: 'eyecare-report.pdf',
                          ),
                        ),
                      ),
                    );
                  } catch (_) {
                    if (mounted) {
                      setState(
                        () =>
                            error = 'Could not generate report. Please retry.',
                      );
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
        ),
      ];
    },
  );
}
