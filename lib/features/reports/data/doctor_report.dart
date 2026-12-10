import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:timezone/timezone.dart' as tz;
import '../../../core/l10n/strings.dart';
import '../../care/domain/care_models.dart';
import '../../care/domain/routine_engine.dart';

class DoctorReport {
  Future<Uint8List> build({
    required CareData data,
    required DateTime start,
    required DateTime end,
    required tz.Location zone,
    required DateTime now,
    String notes = '',
  }) async {
    if (end.isBefore(start) ||
        DateTime.utc(end.year, end.month, end.day)
                .difference(DateTime.utc(start.year, start.month, start.day))
                .inDays >
            366) {
      throw ArgumentError('Invalid reporting period');
    }
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final armenian = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArmenian-Regular.ttf'),
    );
    final document = pw.Document(
      theme: pw.ThemeData.withFont(
        base: font,
        bold: font,
        fontFallback: [armenian],
      ),
    );
    final lang = data.preferences.language;
    String t(String value) => translate(lang, value);
    final summary = ProgressSummary(
      data: data,
      start: start,
      end: end,
      now: now,
      zone: zone,
    );
    final days =
        DateTime.utc(
          end.year,
          end.month,
          end.day,
        ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
        1;
    final medication = data.events
        .where(
          (e) =>
              e.kind == CareKind.medication &&
              e.completedAt != null &&
              dayKey(tz.TZDateTime.from(e.at, zone)).compareTo(dayKey(start)) >=
                  0 &&
              dayKey(tz.TZDateTime.from(e.at, zone)).compareTo(dayKey(end)) <=
                  0,
        )
        .toList();
    pw.Widget heading(String value) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
      child: pw.Text(
        t(value),
        style: pw.TextStyle(
          fontSize: 15,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.teal800,
        ),
      ),
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        maxPages: 200,
        header: (c) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'EyeCare AI',
              style: const pw.TextStyle(color: PdfColors.teal800),
            ),
            pw.Text(
              '${dayKey(start)} - ${dayKey(end)}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
        footer: (c) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${c.pageNumber} / ${c.pagesCount}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        build: (c) => [
          heading('Self-reported eye wellness summary'),
          pw.Text(t('Self-reported symptoms, not a diagnosis.')),
          pw.SizedBox(height: 8),
          pw.Text(
            '${t('Recorded days')}: ${summary.entries.length}/$days   |   ${t('Completed breaks')}: ${summary.breaks}',
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${t('Routine adherence')}: ${summary.adherence == null ? t('No due tasks recorded') : '${(summary.adherence! * 100).round()}% (${summary.completed}/${summary.planned})'}',
          ),
          pw.SizedBox(height: 8),
          pw.Text('${zone.name} · ${dayKey(tz.TZDateTime.from(now, zone))}'),
          pw.SizedBox(height: 12),
          pw.Text(
            t(
              'Only tasks recorded by the app are counted. Missing days stay blank. Observed changes do not prove a cure or causation.',
            ),
          ),
          heading('History'),
          if (summary.entries.isEmpty)
            pw.Text(
              t(
                'No check-ins yet. Missing days are not treated as zero symptoms.',
              ),
            ),
          for (final e in summary.entries) ...[
            pw.Inseparable(
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(height: 12),
                  pw.Text(
                    '${e.day} · ${t(switch (e.eye) {
                      'left' => 'Left eye',
                      'right' => 'Right eye',
                      _ => 'Both eyes',
                    })}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    '${t('Dryness')}: ${e.dryness}/10   ${t('Blurry distance vision')}: ${e.blur}/10\n${t('Eye fatigue')}: ${e.fatigue}/10   ${t('Headache')}: ${e.headache}/10\n${t('Estimated screen hours')}: ${e.screenHours.toStringAsFixed(1)}',
                  ),
                ],
              ),
            ),
            if (e.notes.isNotEmpty)
              pw.Text(e.notes, overflow: pw.TextOverflow.span),
          ],
          heading('Medication adherence (self-reported)'),
          if (medication.isEmpty)
            pw.Text(t('No medication adherence recorded.')),
          for (final e in medication)
            pw.Text(
              '${tz.TZDateTime.from(e.at, zone).toString().substring(0, 16)} · ${t(e.skipped ? 'Skipped (self-reported)' : 'Taken (self-reported)')} · ${tz.TZDateTime.from(e.completedAt!, zone).toString().substring(0, 16)} · ${e.instructions}',
            ),
          if (data.preferences.clinicianInstructions.isNotEmpty) ...[
            heading('Clinician or user-provided medication instructions'),
            pw.Text(
              data.preferences.clinicianInstructions,
              overflow: pw.TextOverflow.span,
            ),
          ],
          heading('Notes for the ophthalmologist'),
          pw.Text(
            notes.trim().isEmpty ? '—' : notes.trim(),
            overflow: pw.TextOverflow.span,
          ),
          if (summary.entries.isNotEmpty) ...[
            pw.NewPage(),
            heading('Dryness'),
            ...chartRows(summary.entries, t, (e) => e.dryness),
            heading('Eye fatigue'),
            ...chartRows(summary.entries, t, (e) => e.fatigue),
          ],
        ],
      ),
    );
    return document.save();
  }

  List<pw.Widget> chartRows(
    List<SymptomEntry> entries,
    String Function(String) t,
    int Function(SymptomEntry) score,
  ) => [
    pw.Text(
      '${t('Self-reported symptoms, not a diagnosis.')} 0-10',
      style: const pw.TextStyle(fontSize: 9),
    ),
    for (final e in entries)
      pw.Inseparable(
        child: pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: 78,
                child: pw.Text(e.day, style: const pw.TextStyle(fontSize: 9)),
              ),
              pw.SizedBox(
                width: 300,
                child: pw.Align(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Container(
                    width: score(e) * 28.0 + 1,
                    height: 9,
                    color: PdfColors.teal600,
                  ),
                ),
              ),
              pw.Text('${score(e)}/10', style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
      ),
  ];
}
