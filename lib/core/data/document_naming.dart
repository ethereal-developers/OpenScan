/// How documents are named when the user has not named them.
///
/// A document's folder name is also its identity: it is what the library
/// shows for an unnamed document, what an export is filed under, and —
/// because the folder is created before the database row exists — where
/// the created timestamp is read back from.
library;

/// The name a document gets when it is created: `OpenScan-2026-08-26-…`,
/// ending in [DateTime.millisecondsSinceEpoch].
///
/// The date is there to be read and the epoch stamp to be unique — two
/// documents started in the same second still get different folders, and
/// the whole name is safe on every filesystem an export can land on. The
/// previous scheme, `OpenScan 2026-08-26 22:29:11.375905`, was neither:
/// it carried spaces and colons, and colons are illegal on FAT and exFAT
/// volumes, which is exactly where an SD card or a USB drive lands.
String defaultDocumentName(DateTime at) {
  final month = at.month.toString().padLeft(2, '0');
  final day = at.day.toString().padLeft(2, '0');
  return 'OpenScan-${at.year}-$month-$day-${at.millisecondsSinceEpoch}';
}

/// The moment a document named [name] was created, or null if the name
/// does not carry one — a name the user chose, or something unrecognised.
///
/// Reads both schemes. Documents scanned before the rename keep their old
/// folder names on disk (renaming a folder means rewriting every page path
/// that points into it, for a cosmetic gain), so the old shape has to stay
/// readable indefinitely, not just across one upgrade.
DateTime? createdFromDocumentName(String name) {
  final current = RegExp(r'^OpenScan-\d{4}-\d{2}-\d{2}-(\d+)$').firstMatch(name);
  if (current != null) {
    final millis = int.tryParse(current.group(1)!);
    if (millis != null) return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  // Legacy: 'OpenScan <ISO 8601>', the DateTime's own toString().
  if (name.startsWith('OpenScan ')) {
    return DateTime.tryParse(name.substring('OpenScan '.length));
  }
  return null;
}

/// Whether [name] is one this app generated rather than one the user
/// chose, in either scheme.
bool isGeneratedDocumentName(String name) =>
    createdFromDocumentName(name) != null;

/// The filename an export of [documentName] is filed under, without an
/// extension.
///
/// The export is named after the document, whatever the document is
/// called: a name the user chose, or the generated one they have been
/// looking at in the library. Finding the file afterwards means matching
/// it to what the app showed, so the two do not get to differ — an
/// unnamed document exports under its own name rather than a second
/// timestamp minted at the moment of export.
///
/// The only change is stripping what a filesystem would object to:
/// punctuation. Letters, marks and digits of every script are kept, so
/// `Café` and `发票 2026` still say what they are — and two documents
/// whose names differ only in such characters do not export to the same
/// file. [defaultDocumentName] is a fallback for the one case that leaves
/// nothing behind: a name made entirely of punctuation.
String exportFileName(String documentName, {DateTime? now}) {
  final cleaned = documentName
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N} _-]', unicode: true), '')
      .trim()
      .replaceAll(RegExp(r'\s+'), '_');
  return cleaned.isEmpty ? defaultDocumentName(now ?? DateTime.now()) : cleaned;
}
