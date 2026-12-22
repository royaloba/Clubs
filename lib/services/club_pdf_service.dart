import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/config/app_config.dart';
import '../models/portal.dart';
import 'report_download_stub.dart'
    if (dart.library.io) 'report_download_io.dart'
    if (dart.library.html) 'report_download_web.dart';

/// Builds the shareable "work outline" PDF: one formatted A4 section per
/// club, covering every piece of work the learner has logged.
///
/// Hard rule (AGENTS.md): only the mentor's confirmed mark is the mark of
/// record. Confirmed scores come exclusively from submissions where
/// `isConfirmed` is true and `markOfRecord` is set. An unconfirmed AI draft
/// is never printed as a score — it is listed, labelled as a draft, with no
/// number attached.
class ClubPdfService {
  ClubPdfService._();

  static final DateFormat _df = DateFormat('d MMM yyyy');

  /// e.g. `clubes-work-outline-zara-bello-2026-11-01.pdf`
  static String suggestedFilename(String learnerName) {
    final slug = learnerName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final who = slug.isEmpty ? 'learner' : slug;
    final day = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return 'clubes-work-outline-$who-$day.pdf';
  }

  /// Builds the PDF and hands the bytes to the platform save channel
  /// (`saveReportBytes`, conditionally imported). Returns the saved path or
  /// a guidance message on platforms that cannot write files.
  static Future<String> export({
    required List<ClubWorkOutline> outlines,
    required String learnerName,
  }) async {
    final bytes =
        await buildBytes(outlines: outlines, learnerName: learnerName);
    return saveReportBytes(suggestedFilename(learnerName), bytes);
  }

  static Future<List<int>> buildBytes({
    required List<ClubWorkOutline> outlines,
    required String learnerName,
  }) {
    final now = DateTime.now();
    final safeName =
        learnerName.trim().isEmpty ? 'Learner' : learnerName.trim();

    final totalPoints = outlines.fold<int>(0, (s, o) => s + o.points);
    final totalVerified = outlines.fold<int>(0, (s, o) => s + o.verifiedCount);
    final totalConfirmed = outlines.fold<int>(
      0,
      (s, o) => s + o.submissions.where((s2) => s2.isConfirmed).length,
    );
    final totalDrafts = outlines.fold<int>(
      0,
      (s, o) => s + o.submissions.where((s2) => !s2.isConfirmed).length,
    );

    final accent = PdfColor.fromInt(0xFF3B3BF5);
    final ink = PdfColor.fromInt(0xFF15152E);
    final muted = PdfColor.fromInt(0xFF5B5B78);
    final line = PdfColor.fromInt(0xFFCFD0E6);
    final tint = PdfColor.fromInt(0xFFEEF0FB);
    final mint = PdfColor.fromInt(0xFF0C5B3C);

    final doc = pw.Document(
      title: 'Clubes work outline — $safeName',
      author: 'Clubes',
      creator: 'Clubes · ${AppConfig.assistantName}',
    );

    pw.Widget clubHeading(String text) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            text,
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: ink,
            ),
          ),
        );

    pw.Widget sectionHeading(String text) => pw.Container(
          margin: const pw.EdgeInsets.fromLTRB(0, 14, 0, 6),
          padding: const pw.EdgeInsets.only(bottom: 3),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: line, width: 0.8),
            ),
          ),
          child: pw.Text(
            text.toUpperCase(),
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: accent,
              letterSpacing: 1.1,
            ),
          ),
        );

    pw.Widget bullet(String text) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                margin: const pw.EdgeInsets.only(top: 4, right: 5),
                width: 3,
                height: 3,
                decoration: pw.BoxDecoration(
                  color: accent,
                  shape: pw.BoxShape.circle,
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  text,
                  style: pw.TextStyle(fontSize: 10, color: ink),
                ),
              ),
            ],
          ),
        );

    pw.Widget feedbackQuote(String text) => pw.Container(
          width: double.infinity,
          margin: const pw.EdgeInsets.only(bottom: 6),
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            color: tint,
            border: pw.Border(
              left: pw.BorderSide(color: accent, width: 2.5),
            ),
          ),
          child: pw.Text(
            '"$text"',
            style: pw.TextStyle(
              fontSize: 10,
              fontStyle: pw.FontStyle.italic,
              color: ink,
            ),
          ),
        );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(40, 42, 40, 48),
        footer: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: line, width: 0.8),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Clubes · ${AppConfig.assistantName}',
                style: pw.TextStyle(fontSize: 8.5, color: muted),
              ),
              pw.Text(
                'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                style: pw.TextStyle(fontSize: 8.5, color: muted),
              ),
            ],
          ),
        ),
        build: (ctx) => [
          // ------------------------------------------------ cover page
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(24),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(14),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'CLUBES',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                    letterSpacing: 2.5,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  '$safeName\u2019s Work Outline',
                  style: pw.TextStyle(
                    fontSize: 26,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Everything ${safeName.split(' ').first} built across every club — '
                  'verified by mentors, marks of record only.',
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: PdfColor.fromInt(0xD9DBF2),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Generated ${DateFormat('d MMM yyyy, HH:mm').format(now)}',
            style: pw.TextStyle(fontSize: 10, color: muted),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _coverStat('Clubs', '${outlines.length}'),
              _coverStat('Points', '$totalPoints'),
              _coverStat('Verified work', '$totalVerified'),
              _coverStat('Confirmed marks', '$totalConfirmed'),
            ],
          ),
          if (totalDrafts > 0) ...[
            pw.SizedBox(height: 10),
            pw.Text(
              '$totalDrafts AI draft${totalDrafts == 1 ? '' : 's'} pending '
              'teacher confirmation — drafts are shown without a score.',
              style: pw.TextStyle(
                fontSize: 9.5,
                fontStyle: pw.FontStyle.italic,
                color: muted,
              ),
            ),
          ],
          if (outlines.isEmpty) ...[
            pw.SizedBox(height: 24),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: tint,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Text(
                'No club work recorded yet. Finished lessons and verified '
                'submissions will appear here, one section per club.',
                style: pw.TextStyle(fontSize: 11, color: muted),
              ),
            ),
          ],

          // ------------------------------------------- one section per club
          for (final o in outlines) ...[
            pw.NewPage(),
            clubHeading(o.clubTitle),
            pw.Text(
              'Mentor ${o.mentorName} · Level ${o.level} · '
              '${o.verifiedCount} verified · ${o.points} points',
              style: pw.TextStyle(fontSize: 10.5, color: muted),
            ),

            // modules covered
            if (o.modules.isNotEmpty) ...[
              sectionHeading('Modules covered'),
              for (final m in o.modules) bullet(m),
            ],

            // completed work table
            sectionHeading('Completed work'),
            if (o.logEntries.isEmpty)
              pw.Text(
                'No logged activities in this club yet.',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontStyle: pw.FontStyle.italic,
                  color: muted,
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: const ['Activity', 'Date', 'Points', 'Status'],
                data: [
                  for (final e in o.logEntries)
                    <String>[
                      e.title,
                      _df.format(e.completedAt),
                      '${e.points}',
                      e.verifiedByMentor ? 'Verified' : 'Pending',
                    ],
                ],
                headerStyle: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: muted,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.white,
                ),
                cellStyle: pw.TextStyle(fontSize: 9.5, color: ink),
                cellAlignment: pw.Alignment.centerLeft,
                columnWidths: const {
                  0: pw.FlexColumnWidth(5),
                  1: pw.FlexColumnWidth(2.2),
                  2: pw.FlexColumnWidth(1.4),
                  3: pw.FlexColumnWidth(2),
                },
                border: pw.TableBorder.all(color: line, width: 0.6),
              ),

            // confirmed marks — mark of record only
            sectionHeading('Confirmed mentor marks'),
            ...() {
              final confirmed = o.submissions
                  .where((s) => s.isConfirmed && s.markOfRecord != null)
                  .toList()
                ..sort((a, b) => b.confirmedAt!.compareTo(a.confirmedAt!));
              if (confirmed.isEmpty) {
                return <pw.Widget>[
                  pw.Text(
                    'No confirmed marks yet — they appear once the mentor '
                    'confirms a mark.',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontStyle: pw.FontStyle.italic,
                      color: muted,
                    ),
                  ),
                ];
              }
              return <pw.Widget>[
                pw.TableHelper.fromTextArray(
                  headers: const ['Assignment', 'Confirmed', 'Score'],
                  data: [
                    for (final s in confirmed)
                      <String>[
                        s.assignment,
                        _df.format(s.confirmedAt!),
                        '${s.markOfRecord}/${s.teacherMarks.isEmpty ? s.aiMarks.length : s.teacherMarks.length}',
                      ],
                  ],
                  headerStyle: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: mint,
                  ),
                  cellStyle: pw.TextStyle(fontSize: 9.5, color: ink),
                  cellAlignment: pw.Alignment.centerLeft,
                  columnWidths: const {
                    0: pw.FlexColumnWidth(5),
                    1: pw.FlexColumnWidth(2.4),
                    2: pw.FlexColumnWidth(1.6),
                  },
                  border: pw.TableBorder.all(color: line, width: 0.6),
                ),
              ];
            }(),

            // drafts — visible, labelled, never scored
            ...() {
              final drafts = o.submissions.where((s) => !s.isConfirmed).toList();
              if (drafts.isEmpty) return <pw.Widget>[];
              return <pw.Widget>[
                pw.SizedBox(height: 8),
                for (final s in drafts)
                  pw.Container(
                    width: double.infinity,
                    margin: const pw.EdgeInsets.only(bottom: 4),
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: pw.BoxDecoration(
                      color: tint,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Text(
                      '${s.assignment} — AI draft, pending teacher '
                      'confirmation (${_df.format(s.capturedAt)})',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontStyle: pw.FontStyle.italic,
                        color: muted,
                      ),
                    ),
                  ),
              ];
            }(),

            // mentor feedback
            if (o.mentorFeedback.isNotEmpty) ...[
              sectionHeading('Mentor feedback'),
              for (final f in o.mentorFeedback) feedbackQuote(f),
            ],
          ],
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _coverStat(String label, String value) => pw.Expanded(
        child: pw.Container(
          margin: const pw.EdgeInsets.symmetric(horizontal: 3),
          padding: const pw.EdgeInsets.symmetric(vertical: 10),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFEEF0FB),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            children: [
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF15152E),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                label.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 7,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF5B5B78),
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      );
}
