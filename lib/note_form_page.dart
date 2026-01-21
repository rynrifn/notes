import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'note.dart';
import 'note_db.dart';
import 'firebase/notif_service.dart';

class NoteFormPage extends StatefulWidget {
  final Note? note;
  const NoteFormPage({super.key, this.note});

  @override
  State<NoteFormPage> createState() => _NoteFormPageState();
}

class _NoteFormPageState extends State<NoteFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleC = TextEditingController();
  final _contentC = TextEditingController();
  final NoteDb _db = NoteDb.instance;

  DateTime? _deadline;

  bool get _isEdit => widget.note != null;
  bool _saving = false;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _titleC.text = widget.note!.title;
      _contentC.text = widget.note!.content;
      _deadline = widget.note!.deadline;
    }
  }

  @override
  void dispose() {
    _titleC.dispose();
    _contentC.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
    );

    if (picked != null) {
      setState(() => _deadline = picked);
    }
  }

  Future<void> _saveNote() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final noteId = _isEdit ? widget.note!.id : null;
      final createdAt = _isEdit ? widget.note!.createdAt : DateTime.now();

      final note = Note(
        id: noteId,
        title: _titleC.text.trim(),
        content: _contentC.text.trim(),
        createdAt: createdAt,
        deadline: _deadline,
      );

      final noteMap = {
        'title': note.title,
        'content': note.content,
        'createdAt': note.createdAt.toIso8601String(),
        'deadline': note.deadline?.toIso8601String(),
        'userId': _auth.currentUser?.uid ?? '',
      };

      if (_isEdit && note.id != null) {
        // Tambahkan id ke noteMap untuk update
        final updateMap = Map<String, dynamic>.from(noteMap);
        updateMap['id'] = note.id!;

        await _db.update(updateMap);

        // Cancel dan schedule ulang notifikasi untuk note yang diedit
        if (_deadline != null) {
          await NotifService.instance.cancelForNote(note.id!.toString());
          await NotifService.instance.scheduleForNote(
            noteId: note.id!.toString(),
            title: note.title,
            deadlineDateOnly: _deadline,
          );
        } else {
          // Jika deadline dihapus, cancel notifikasi
          await NotifService.instance.cancelForNote(note.id!.toString());
        }
      } else {
        final newId = await _db.insert(noteMap);
        // Schedule notification for new note
        if (_deadline != null) {
          await NotifService.instance.scheduleForNote(
            noteId: newId.toString(),
            title: note.title,
            deadlineDateOnly: _deadline,
          );
        }
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      print('Error saving note: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deadlineText = _deadline == null
        ? 'Tanpa deadline (Non-priority)'
        : DateFormat('dd MMM yyyy').format(_deadline!);

    final previewColor = noteColorByDeadline(_deadline);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Note' : 'Tambah Note'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: previewColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Preview warna (berdasarkan deadline)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _titleC,
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Judul wajib' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _contentC,
                decoration: const InputDecoration(
                  labelText: 'Isi',
                  border: OutlineInputBorder(),
                ),
                minLines: 4,
                maxLines: 8,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Isi wajib' : null,
              ),
              const SizedBox(height: 16),

              Text('Deadline: $deadlineText'),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDeadline,
                      icon: const Icon(Icons.calendar_today),
                      label: const Text('Pilih Deadline'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _deadline == null
                          ? null
                          : () => setState(() => _deadline = null),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Hapus Deadline'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _saving ? null : _saveNote,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
