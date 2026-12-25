import 'package:sqflite/sqflite.dart' show DatabaseException;

/// For the system log. A database error repeats everything that was to be saved,
/// and that includes the words on the person's images. This keeps its number
/// only.
Object withoutValues(Object error) => error is DatabaseException
    ? 'The database failed with code ${error.getResultCode()}.'
    : error;
