import 'package:dongtam/data/models/customer/customer_credit_request_model.dart';
import 'package:dongtam/presentation/components/shared/other/resizable_dialog.dart';
import 'package:dongtam/utils/handleError/show_snack_bar.dart';
import 'package:dongtam/utils/helper/reponsive/reponsive_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pasteboard/pasteboard.dart';

class PasteMultiImages extends StatefulWidget {
  final List<CustomerCreditImageModel> existingImages;
  final List<Uint8List> pickedImages;
  final void Function(int imageId) onRemoveExisting;
  final void Function(List<Uint8List> addedBytes) onAddImages;
  final void Function(int index) onRemovePicked;

  const PasteMultiImages({
    super.key,
    required this.existingImages,
    required this.pickedImages,
    required this.onRemoveExisting,
    required this.onAddImages,
    required this.onRemovePicked,
  });

  @override
  State<PasteMultiImages> createState() => _PasteMultiImagesState();
}

class _PasteMultiImagesState extends State<PasteMultiImages> {
  Future<void> _pickImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null) return;

    final bytesList = result.files.map((f) => f.bytes).whereType<Uint8List>().toList();
    if (bytesList.isNotEmpty) {
      widget.onAddImages(bytesList);
    }
  }

  Future<void> _handlePaste() async {
    final imageBytes = await Pasteboard.image;
    if (imageBytes != null) {
      widget.onAddImages([imageBytes]);
      if (!mounted) return;
      showSnackBarSuccess(context, "Đã dán ảnh từ Clipboard!");
    } else {
      if (!mounted) return;
      showSnackBarError(context, "Không tìm thấy ảnh trong Clipboard!");
    }
  }

  void _showGalleryPreview(int initialIndex) {
    final total = widget.existingImages.length + widget.pickedImages.length;
    if (total == 0) return;

    showCreditImagesGalleryDialog(
      context: context,
      existingImages: widget.existingImages,
      pickedImages: widget.pickedImages,
      initialIndex: initialIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = widget.existingImages.length + widget.pickedImages.length;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyV, control: true): _handlePaste,
        const SingleActivator(LogicalKeyboardKey.keyV, meta: true): _handlePaste,
      },
      child: Focus(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                  label: const Text(
                    "Chọn nhiều ảnh",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _handlePaste,
                  icon: const Icon(Icons.paste, size: 18),
                  label: const Text(
                    "Dán ảnh",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                Text(
                  "Đã chọn: $totalCount ảnh",
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (totalCount == 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  "Chưa có ảnh chứng từ đính kèm\n(Nhấn 'Chọn nhiều ảnh' hoặc Ctrl+V để dán nhiều ảnh)",
                  style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey, fontSize: 13.5),
                  textAlign: TextAlign.center,
                ),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (int i = 0; i < widget.existingImages.length; i++)
                    _buildThumbnail(
                      index: i,
                      child: Image.network(
                        widget.existingImages[i].imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, _, _) => const Center(
                              child: Icon(Icons.broken_image_outlined, color: Colors.red),
                            ),
                      ),
                      onRemove: () => widget.onRemoveExisting(widget.existingImages[i].imageId),
                    ),
                  for (int j = 0; j < widget.pickedImages.length; j++)
                    _buildThumbnail(
                      index: widget.existingImages.length + j,
                      child: Image.memory(widget.pickedImages[j], fit: BoxFit.cover),
                      onRemove: () => widget.onRemovePicked(j),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail({
    required int index,
    required Widget child,
    required VoidCallback onRemove,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: () => _showGalleryPreview(index),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 108,
            height: 108,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
              color: Colors.grey.shade100,
            ),
            child: ClipRRect(borderRadius: BorderRadius.circular(7), child: child),
          ),
        ),

        Positioned(
          top: -6,
          right: -6,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.white, size: 14),
            ),
          ),
        ),
      ],
    );
  }
}

void showCreditImagesGalleryDialog({
  required BuildContext context,
  required List<CustomerCreditImageModel> existingImages,
  List<Uint8List> pickedImages = const [],
  int initialIndex = 0,
}) {
  final total = existingImages.length + pickedImages.length;
  if (total == 0) return;

  int currentIndex = initialIndex.clamp(0, total - 1);

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          Widget buildImageItem(int index, {required BoxFit fit}) {
            if (index < existingImages.length) {
              return Image.network(
                existingImages[index].imageUrl,
                fit: fit,
                errorBuilder:
                    (_, _, _) => const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.broken_image_outlined, color: Colors.red, size: 42),
                          SizedBox(height: 8),
                          Text("Lỗi tải ảnh", style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(child: CircularProgressIndicator(color: Colors.white));
                },
              );
            }
            final pickedIdx = index - existingImages.length;
            return Image.memory(pickedImages[pickedIdx], fit: fit);
          }

          final screenSize = MediaQuery.of(context).size;
          final isCompact = screenSize.width < 600;
          final targetMaxHeight = (screenSize.height * 0.9).clamp(320.0, 900.0);
          final horizontalArrowInset = isCompact ? 36.0 : 52.0;
          final thumbSize = isCompact ? 52.0 : 64.0;
          final thumbBarHeight = isCompact ? 72.0 : 84.0;

          return ResizableDialog(
            initialWidth: ResponsiveSize.getWidth(context, ResponsiveType.xLarge),
            minWidth: 320,
            maxWidth: 1200,
            minHeight: 320,
            maxHeight: targetMaxHeight,
            backgroundColor: Colors.black87,
            borderRadius: 12,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SizedBox(
                  height: constraints.maxHeight,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                "Ảnh chứng từ (${currentIndex + 1} / $total)",
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isCompact ? 14.5 : 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(dialogContext).pop(),
                              icon: const Icon(Icons.close, color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: horizontalArrowInset),
                                child: InteractiveViewer(
                                  child: Center(
                                    child: buildImageItem(currentIndex, fit: BoxFit.contain),
                                  ),
                                ),
                              ),
                              if (total > 1) ...[
                                Positioned(
                                  left: 0,
                                  child: IconButton(
                                    onPressed:
                                        currentIndex > 0
                                            ? () => setDialogState(() => currentIndex--)
                                            : null,
                                    icon: Icon(Icons.chevron_left, size: isCompact ? 28 : 36),
                                    color: Colors.white,
                                    disabledColor: Colors.white24,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  child: IconButton(
                                    onPressed:
                                        currentIndex < total - 1
                                            ? () => setDialogState(() => currentIndex++)
                                            : null,
                                    icon: Icon(Icons.chevron_right, size: isCompact ? 28 : 36),
                                    color: Colors.white,
                                    disabledColor: Colors.white24,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (total > 1)
                          Container(
                            height: thumbBarHeight,
                            padding: const EdgeInsets.only(top: 10),
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: total,
                              separatorBuilder: (_, _) => const SizedBox(width: 8),
                              itemBuilder: (_, idx) {
                                final isSelected = idx == currentIndex;
                                return InkWell(
                                  onTap: () => setDialogState(() => currentIndex = idx),
                                  child: Container(
                                    width: thumbSize,
                                    height: thumbSize,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: isSelected ? Colors.blueAccent : Colors.white24,
                                        width: isSelected ? 2.5 : 1,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: buildImageItem(idx, fit: BoxFit.cover),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      );
    },
  );
}
