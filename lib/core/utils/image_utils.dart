import 'dart:typed_data';
import 'package:image/image.dart' as img;

class ImageUtils {
  /// Converts an [img.Image] to a Float32List tensor formatted for ONNX.
  /// Output shape is typically [1, 3, height, width] with RGB values normalized.
  static Float32List imageToFloat32Tensor(img.Image image, {
    required int targetWidth, 
    required int targetHeight,
    List<double> mean = const [0.5, 0.5, 0.5],
    List<double> std = const [0.5, 0.5, 0.5],
  }) {
    // 1. Calculate scaled sizes to preserve aspect ratio
    final double srcAspect = image.width / image.height;
    final double dstAspect = targetWidth / targetHeight;
    
    int scaledWidth = targetWidth;
    int scaledHeight = targetHeight;
    int xOffset = 0;
    int yOffset = 0;
    
    if (srcAspect > dstAspect) {
      // Image is wider: fit to width, pad height
      scaledHeight = (targetWidth / srcAspect).round();
      yOffset = ((targetHeight - scaledHeight) / 2).round();
    } else {
      // Image is taller: fit to height, pad width
      scaledWidth = (targetHeight * srcAspect).round();
      xOffset = ((targetWidth - scaledWidth) / 2).round();
    }

    // 2. Resize original image to scaled dimensions
    final resizedImage = img.copyResize(
      image, 
      width: scaledWidth, 
      height: scaledHeight, 
      interpolation: img.Interpolation.linear,
    );

    // 3. Create a square 3-channel padded image (filled with neutral grey 127)
    final paddedImage = img.Image(
      width: targetWidth,
      height: targetHeight,
      numChannels: 3,
    );
    for (int y = 0; y < targetHeight; y++) {
      for (int x = 0; x < targetWidth; x++) {
        paddedImage.setPixelRgb(x, y, 127, 127, 127);
      }
    }
    
    // 4. Copy the resized image pixels into the center
    for (int y = 0; y < scaledHeight; y++) {
      for (int x = 0; x < scaledWidth; x++) {
        final pixel = resizedImage.getPixel(x, y);
        paddedImage.setPixelRgb(
          x + xOffset, 
          y + yOffset, 
          pixel.r.toInt(), 
          pixel.g.toInt(), 
          pixel.b.toInt(),
        );
      }
    }

    // 5. Convert to NCHW flat tensor format
    final Float32List float32List = Float32List(1 * 3 * targetHeight * targetWidth);
    
    int index = 0;
    for (int y = 0; y < targetHeight; y++) {
      for (int x = 0; x < targetWidth; x++) {
        final pixel = paddedImage.getPixel(x, y);
        
        // Normalize RGB values
        final r = (pixel.r / 255.0 - mean[0]) / std[0];
        final g = (pixel.g / 255.0 - mean[1]) / std[1];
        final b = (pixel.b / 255.0 - mean[2]) / std[2];

        // NCHW format
        float32List[index] = r;
        float32List[targetHeight * targetWidth + index] = g;
        float32List[2 * targetHeight * targetWidth + index] = b;
        
        index++;
      }
    }
    
    return float32List;
  }

  /// Extracts the highest scoring bounding box from YOLO output
  static Rect? getBestBoundingBox(List<double> output, int imageWidth, int imageHeight) {
    // A simplified YOLOv8n parser for person class (class 0)
    // YOLOv8 output is usually [1, 84, 8400] where 84 = 4 bbox coords + 80 classes
    // Note: Actual parsing requires exact dimensions, this is pseudo-logic 
    // for demonstration until the exact ONNX output shape is confirmed.
    
    // For this demonstration, we'll return a center crop if YOLO fails
    // or assume we use the full image for now.
    
    // Fallback: returning the center 80% of the image as a pseudo-box
    return Rect.fromLTWH(
      imageWidth * 0.1, 
      imageHeight * 0.1, 
      imageWidth * 0.8, 
      imageHeight * 0.8
    );
  }

  /// Applies an alpha mask to an image. Both must be the same dimensions.
  static img.Image applyMask(img.Image source, Float32List mask, int maskWidth, int maskHeight) {
    // 1. Calculate the scaled sizes and offsets used for letterbox padding
    final double srcAspect = source.width / source.height;
    final double dstAspect = maskWidth / maskHeight;
    
    int scaledWidth = maskWidth;
    int scaledHeight = maskHeight;
    int xOffset = 0;
    int yOffset = 0;
    
    if (srcAspect > dstAspect) {
      scaledHeight = (maskWidth / srcAspect).round();
      yOffset = ((maskHeight - scaledHeight) / 2).round();
    } else {
      scaledWidth = (maskHeight * srcAspect).round();
      xOffset = ((maskWidth - scaledWidth) / 2).round();
    }

    // 2. Create a 4-channel mask image containing ONLY the active region (cropping the padding)
    final maskImage = img.Image(
      width: scaledWidth,
      height: scaledHeight,
      numChannels: 4,
    );
    
    for (int y = 0; y < scaledHeight; y++) {
      for (int x = 0; x < scaledWidth; x++) {
        final paddedX = x + xOffset;
        final paddedY = y + yOffset;
        final index = paddedY * maskWidth + paddedX;
        
        // More aggressive soft thresholding (threshold at 0.6) to cut out background path/shoes errors
        final val = mask[index];
        double alphaVal = 0.0;
        if (val > 0.6) {
          alphaVal = ((val - 0.6) / 0.35).clamp(0.0, 1.0);
        }
        final alpha = (alphaVal * 255).toInt();
        maskImage.setPixelRgba(x, y, alpha, alpha, alpha, 255);
      }
    }

    // 3. Resize mask to match source image
    final resizedMask = img.copyResize(
      maskImage, 
      width: source.width, 
      height: source.height, 
      interpolation: img.Interpolation.linear,
    );

    // 4. Create a new 4-channel destination image
    final result = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );

    // 5. Copy source pixels and apply resized mask's alpha value
    for (int y = 0; y < result.height; y++) {
      for (int x = 0; x < result.width; x++) {
        final srcPixel = source.getPixel(x, y);
        final maskPixel = resizedMask.getPixel(x, y);
        
        result.setPixelRgba(
          x, 
          y, 
          srcPixel.r.toInt(), 
          srcPixel.g.toInt(), 
          srcPixel.b.toInt(), 
          maskPixel.r.toInt(),
        );
      }
    }

    return result;
  }
}

class Rect {
  final double left;
  final double top;
  final double width;
  final double height;
  
  Rect.fromLTWH(this.left, this.top, this.width, this.height);
}
