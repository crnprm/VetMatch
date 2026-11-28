/// Longest base64 text stored in one Firestore document (ADR-001).
/// A document holds at most 1 MiB, so this leaves room for the other fields.
const maxImageBase64Length = 900 * 1024;
