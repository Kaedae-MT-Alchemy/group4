/// Reads employee rows pasted from Excel or a CSV file.
///
/// Supported columns (header row is optional, order is fixed):
///   name, email, department, job role
/// Separators: comma, semicolon or tab (Excel copy/paste uses tabs).
class ImportRow {
  final int line; // 1-based line number in the pasted text
  final String name;
  final String email; // lowercase
  final String department;
  final String jobRole;

  /// null when the row is fine, otherwise the reason it will be skipped.
  final String? problem;

  const ImportRow({
    required this.line,
    required this.name,
    required this.email,
    required this.department,
    required this.jobRole,
    this.problem,
  });

  bool get ok => problem == null;
}

class ImportResult {
  final List<ImportRow> rows;
  const ImportResult(this.rows);

  List<ImportRow> get valid => rows.where((r) => r.ok).toList();
  List<ImportRow> get skipped => rows.where((r) => !r.ok).toList();
}

final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// Splits one line into cells. Handles "quoted, values" in CSV.
List<String> splitLine(String line) {
  final sep = line.contains('\t')
      ? '\t'
      : (line.contains(';') && !line.contains(',') ? ';' : ',');
  final cells = <String>[];
  final buf = StringBuffer();
  var inQuotes = false;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (c == '"') {
      if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
        buf.write('"');
        i++;
      } else {
        inQuotes = !inQuotes;
      }
    } else if (c == sep && !inQuotes) {
      cells.add(buf.toString().trim());
      buf.clear();
    } else {
      buf.write(c);
    }
  }
  cells.add(buf.toString().trim());
  return cells;
}

bool _looksLikeHeader(List<String> cells) {
  final joined = cells.join(' ').toLowerCase();
  // A header row has no e-mail address in it but mentions a column name.
  return !joined.contains('@') &&
      (joined.contains('name') ||
          joined.contains('email') ||
          joined.contains('department'));
}

/// Parses [text]. [existingEmails] are the e-mails already in the employer's
/// list (lowercase), so duplicates are skipped instead of added twice.
ImportResult parseEmployeeText(
  String text, {
  Set<String> existingEmails = const {},
}) {
  final lines = text.split(RegExp(r'\r?\n'));
  final seen = <String>{...existingEmails};
  final rows = <ImportRow>[];
  var first = true;

  for (var i = 0; i < lines.length; i++) {
    final raw = lines[i];
    if (raw.trim().isEmpty) continue;
    final cells = splitLine(raw);
    if (first) {
      first = false;
      if (_looksLikeHeader(cells)) continue;
    }

    String cell(int n) => n < cells.length ? cells[n].trim() : '';
    final name = cell(0);
    final email = cell(1).toLowerCase();
    final dept = cell(2);
    final role = cell(3);

    String? problem;
    if (name.isEmpty) {
      problem = 'Name is missing';
    } else if (!_emailPattern.hasMatch(email)) {
      problem = 'Email is not valid';
    } else if (dept.isEmpty) {
      problem = 'Department is missing';
    } else if (seen.contains(email)) {
      problem = 'Email already added';
    }
    if (problem == null) seen.add(email);

    rows.add(ImportRow(
      line: i + 1,
      name: name,
      email: email,
      department: dept,
      jobRole: role,
      problem: problem,
    ));
  }
  return ImportResult(rows);
}

/// Text for the "download template" button.
const String kEmployeeCsvTemplate =
    'Name,Email,Department,Job Role\r\n'
    'Aisha Rahman,aisha@example.com,Human Resources,HR Executive\r\n'
    'Daniel Lim,daniel@example.com,Sales,Account Manager\r\n';
