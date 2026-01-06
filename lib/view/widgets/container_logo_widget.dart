import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:docker_copilot_app/utils/logo_utils.dart';

/// Container Logo Widget
/// 根据容器名称或镜像名称自动显示对应的 logo
class ContainerLogoWidget extends StatelessWidget {
  /// 容器名称
  final String? containerName;

  /// 镜像名称
  final String? imageName;

  /// Logo 尺寸
  final double size;

  /// 是否显示背景容器
  final bool showBackground;

  /// 背景颜色透明度
  final double backgroundOpacity;

  /// 圆角半径
  final double borderRadius;

  /// 默认图标
  final IconData? defaultIcon;

  const ContainerLogoWidget({
    super.key,
    required this.containerName,
    this.imageName,
    this.size = 48,
    this.showBackground = true,
    this.backgroundOpacity = 0.1,
    this.borderRadius = 12,
    this.defaultIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logoPath = LogoUtils.getLogoPath(containerName, imageName);

    Widget logoWidget;

    if (logoPath != null) {
      // 根据文件扩展名选择不同的加载方式
      if (logoPath.endsWith('.svg')) {
        logoWidget = _buildSvgLogo(logoPath, theme);
      } else {
        logoWidget = _buildImageLogo(logoPath, theme);
      }
    } else {
      // 显示默认图标
      logoWidget = Icon(
        defaultIcon ?? Icons.inventory_2_outlined,
        size: size * 0.6,
        color: theme.colorScheme.primary,
      );
    }

    if (showBackground) {
      return Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.2),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withOpacity(backgroundOpacity),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: logoWidget,
      );
    } else {
      return SizedBox(
        width: size,
        height: size,
        child: logoWidget,
      );
    }
  }

  /// 构建 SVG logo
  Widget _buildSvgLogo(String path, ThemeData theme) {
    return SvgPicture.asset(
      path,
      width: size * 0.6,
      height: size * 0.6,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(
        theme.colorScheme.primary.withOpacity(0.6),
        BlendMode.srcIn,
      ),
      placeholderBuilder: (context) => _buildErrorWidget(theme),
    );
  }

  /// 构建图片 logo
  Widget _buildImageLogo(String path, ThemeData theme) {
    return Image.asset(
      path,
      width: size * 0.6,
      height: size * 0.6,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return _buildErrorWidget(theme);
      },
    );
  }

  /// 构建错误占位符
  Widget _buildErrorWidget(ThemeData theme) {
    return Icon(
      defaultIcon ?? Icons.inventory_2_outlined,
      size: size * 0.6,
      color: theme.colorScheme.primary,
    );
  }
}
