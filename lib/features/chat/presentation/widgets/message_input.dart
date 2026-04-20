import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/upgrade_prompt_sheet.dart';
import 'voice_record_button.dart';

/// Message input field with send button, image picker, voice recorder, and typing indicator.
class MessageInput extends StatefulWidget {
  const MessageInput({
    super.key,
    required this.onSend,
    this.onSendImage,
    this.onSendAudio,
    this.onTypingChanged,
    this.enabled = true,
    this.isUploading = false,
    this.voiceChatEnabled = true,
  });

  final void Function(String message) onSend;
  final void Function(File image)? onSendImage;
  final void Function(VoiceRecordingResult result)? onSendAudio;
  final void Function(bool isTyping)? onTypingChanged;
  final bool enabled;
  final bool isUploading;
  final bool voiceChatEnabled;

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _picker = ImagePicker();
  bool _hasText = false;
  bool _isTyping = false;
  bool _isRecording = false;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }

    // Handle typing indicator
    if (widget.onTypingChanged != null) {
      if (hasText && !_isTyping) {
        _isTyping = true;
        widget.onTypingChanged!(true);
      }

      // Reset typing timer
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        if (_isTyping) {
          _isTyping = false;
          widget.onTypingChanged!(false);
        }
      });
    }
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // Stop typing indicator
    if (_isTyping && widget.onTypingChanged != null) {
      _isTyping = false;
      widget.onTypingChanged!(false);
    }
    _typingTimer?.cancel();

    widget.onSend(text);
    _controller.clear();
    _focusNode.requestFocus();
  }

  Future<void> _pickAndSendImage() async {
    if (widget.onSendImage == null) return;

    final source = await _showImageSourcePicker();
    if (source == null) return;

    try {
      final image = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );

      if (image == null) return;
      final file = File(image.path);
      if (!await file.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'No se pudo abrir la imagen seleccionada',
                style: GoogleFonts.dmSans(color: Colors.white),
              ),
              backgroundColor: AppColors.accentCoral,
            ),
          );
        }
        return;
      }
      if (!mounted) return;

      final confirmed = await _showImagePreview(file);
      if (confirmed == true) {
        widget.onSendImage!(file);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se pudo abrir la imagen',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    }
  }

  Future<bool?> _showImagePreview(File file) {
    final colors = AppColors.of(context);
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.bgPage,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Enviar imagen',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.5,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Container(
                      height: 180,
                      color: colors.bgCard,
                      alignment: Alignment.center,
                      child: Icon(LucideIcons.imageOff,
                          color: colors.textSecondary, size: 32),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, false),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.border),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Cancelar',
                          style: GoogleFonts.dmSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, true),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.gradientStart,
                              AppColors.gradientEnd,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.send,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Enviar',
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<ImageSource?> _showImageSourcePicker() async {
    final colors = AppColors.of(context);

    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: colors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Enviar una foto',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.accentCoral.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.camera,
                    color: AppColors.accentCoral,
                  ),
                ),
                title: Text(
                  'Tomar foto',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: colors.textPrimary,
                  ),
                ),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.accentIndigo.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.image,
                    color: AppColors.accentIndigo,
                  ),
                ),
                title: Text(
                  'Elegir de galería',
                  style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: colors.textPrimary,
                  ),
                ),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isEnabled = widget.enabled && !widget.isUploading;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: colors.bgPage,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Image button
            if (widget.onSendImage != null && !_isRecording)
              GestureDetector(
                onTap: isEnabled ? _pickAndSendImage : null,
                child: Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border),
                  ),
                  child: widget.isUploading
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.accentCoral,
                          ),
                        )
                      : Icon(
                          LucideIcons.image,
                          color: isEnabled
                              ? colors.textSecondary
                              : colors.textPlaceholder,
                          size: 20,
                        ),
                ),
              ),
            // Text input (hidden during recording)
            if (!_isRecording)
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        enabled: isEnabled,
                        maxLines: 4,
                        minLines: 1,
                        textCapitalization: TextCapitalization.sentences,
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          color: colors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Escribe un mensaje...',
                          hintStyle: GoogleFonts.dmSans(
                            fontSize: 15,
                            color: colors.textPlaceholder,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
            if (!_isRecording) const SizedBox(width: 8),
            // Send button or voice record button
            if (_hasText)
              GestureDetector(
                onTap: isEnabled ? _send : null,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: isEnabled
                        ? const LinearGradient(
                            colors: [AppColors.gradientStart, AppColors.gradientEnd],
                          )
                        : null,
                    color: isEnabled ? null : colors.bgCard,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.send,
                    color: isEnabled ? Colors.white : colors.textPlaceholder,
                    size: 20,
                  ),
                ),
              )
            else if (widget.onSendAudio != null && widget.voiceChatEnabled)
              if (_isRecording)
                Expanded(
                  child: VoiceRecordButton(
                    enabled: isEnabled,
                    onRecordingComplete: (result) {
                      widget.onSendAudio?.call(result);
                    },
                    onRecordingStateChange: (recording) {
                      if (mounted) setState(() => _isRecording = recording);
                    },
                  ),
                )
              else
                VoiceRecordButton(
                  enabled: isEnabled,
                  onRecordingComplete: (result) {
                    widget.onSendAudio?.call(result);
                  },
                  onRecordingStateChange: (recording) {
                    if (mounted) setState(() => _isRecording = recording);
                  },
                )
            else if (widget.onSendAudio != null && !widget.voiceChatEnabled)
              GestureDetector(
                onTap: () => UpgradePromptSheet.show(context, 'voice_chat'),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        LucideIcons.mic,
                        color: colors.textPlaceholder,
                        size: 20,
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Icon(
                          LucideIcons.lock,
                          color: colors.textPlaceholder,
                          size: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              GestureDetector(
                onTap: null,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.send,
                    color: colors.textPlaceholder,
                    size: 20,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
