import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/extensions.dart';

/// Dialpad widget
class Dialpad extends StatelessWidget {
  const Dialpad({
    required this.onDigitPressed,
    required this.onBackspace,
    this.onBackspaceLongPress,
    super.key,
  });

  final void Function(String digit) onDigitPressed;
  final VoidCallback onBackspace;
  final VoidCallback? onBackspaceLongPress;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final buttonSize = (constraints.maxWidth - 48) / 3;
        final buttonHeight = buttonSize * 0.7;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildRow(['1', '2', '3'], buttonSize, buttonHeight),
              _buildRow(['4', '5', '6'], buttonSize, buttonHeight),
              _buildRow(['7', '8', '9'], buttonSize, buttonHeight),
              _buildRowWithSpecials('*', '0', '#', buttonSize, buttonHeight),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRow(List<String> digits, double width, double height) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits
          .map((digit) => _DialpadButton(
                digit: digit,
                subtitle: _getSubtitle(digit),
                onPressed: () => onDigitPressed(digit),
                width: width,
                height: height,
              ))
          .toList(),
    );
  }

  Widget _buildRowWithSpecials(
    String left,
    String center,
    String right,
    double width,
    double height,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _DialpadButton(
          digit: left,
          onPressed: () => onDigitPressed(left),
          width: width,
          height: height,
        ),
        _DialpadButton(
          digit: center,
          subtitle: '+',
          onPressed: () => onDigitPressed(center),
          onLongPress: () => onDigitPressed('+'),
          width: width,
          height: height,
        ),
        GestureDetector(
          onTap: onBackspace,
          onLongPress: onBackspaceLongPress,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(width / 2),
            ),
            child: const Center(
              child: Icon(Icons.backspace_outlined, size: 28),
            ),
          ),
        ),
      ],
    );
  }

  String? _getSubtitle(String digit) {
    const subtitles = {
      '2': 'ABC',
      '3': 'DEF',
      '4': 'GHI',
      '5': 'JKL',
      '6': 'MNO',
      '7': 'PQRS',
      '8': 'TUV',
      '9': 'WXYZ',
    };
    return subtitles[digit];
  }
}

/// Individual dialpad button
class _DialpadButton extends StatelessWidget {
  const _DialpadButton({
    required this.digit,
    required this.onPressed,
    required this.width,
    required this.height,
    this.subtitle,
    this.onLongPress,
  });

  final String digit;
  final String? subtitle;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(width / 2),
        splashColor: AppColors.dialpadButtonPressed,
        highlightColor: AppColors.dialpadButton,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.dialpadButton.withOpacity(0.3),
            borderRadius: BorderRadius.circular(width / 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                digit,
                style: context.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w400,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: context.textTheme.labelSmall?.copyWith(
                    letterSpacing: 2,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
