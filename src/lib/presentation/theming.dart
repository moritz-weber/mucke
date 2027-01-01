import 'package:flutter/material.dart';

const Color DARK1 = Color(0xff141216);
const Color DARK2 = Color(0xFF1e1b21);
const Color DARK25 = Color(0xFF242127);
const Color DARK3 = Color(0xff2e2a33); // 645375 // 241d2b
const Color DARK35 = Color(0xff3d3a42);
const Color DARK4 = Color(0xff56525b);
const Color LIGHT1 = Color(0xff913af1);
const Color LIGHT2 = Color(0xffac5bfb);

const Color DARK_RED = Color(0xff4a0c0c);
const Color RED = Colors.red;
const Color YELLOW = Colors.amber;
const Color GREEN = Color.fromARGB(255, 61, 161, 65);

const double HORIZONTAL_PADDING = 16.0;

ThemeData theme() => ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme(
        primary: DARK2,
        secondary: LIGHT1,
        surface: DARK2,
        // background: DARK2,
        error: RED,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
        // onBackground: Colors.white10, // only seen used in Switch so far
        onError: Colors.white,
        brightness: Brightness.dark,
      ),
      primaryColor: DARK1,
      primaryColorLight: DARK2,
      highlightColor: LIGHT1,
      scaffoldBackgroundColor: DARK2,
      cardTheme: const CardThemeData(
        color: DARK3,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LIGHT1,
          foregroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(width: 1, color: LIGHT1.withValues(alpha: 0.5)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
        foregroundColor: Colors.white,
      )),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: LIGHT2,
        linearTrackColor: DARK4,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            return states.contains(WidgetState.selected) ? LIGHT1 : DARK3;
          }),
          foregroundColor: const WidgetStatePropertyAll<Color>(Colors.white),
          iconColor: const WidgetStatePropertyAll<Color>(Colors.white),
          side: const WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: Colors.transparent),
          ),
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: LIGHT1,
        thumbColor: DARK35,
        inactiveTrackColor: DARK4,
      ),
      // https://api.flutter.dev/flutter/material/TextTheme-class.html
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 28.0,
          fontWeight: FontWeight.w900,
          color: LIGHT1,
        ),
        displayMedium: TextStyle(
          fontSize: 24.0,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
        displaySmall: TextStyle(
          fontSize: 20.0,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
        headlineMedium: TextStyle(
          fontSize: 18.0,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        headlineSmall: TextStyle(
          fontSize: 18.0,
          fontWeight: FontWeight.w400,
          color: Colors.white70,
        ),
        titleLarge: TextStyle(fontSize: 18.0),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: LIGHT2,
        selectionHandleColor: LIGHT1,
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 20.0,
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 20.0,
        ),
      ),
      iconTheme: const IconThemeData(
        color: Colors.white,
      ),
      iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
        foregroundColor: Colors.white,
      )),
      appBarTheme: const AppBarTheme(
        backgroundColor: DARK1,
        elevation: 0.0,
        titleTextStyle: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 20.0,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: DARK1,
        selectedItemColor: LIGHT1,
        selectedLabelStyle: TextStyle(fontSize: 10.0),
        unselectedLabelStyle: TextStyle(fontSize: 10.0),
        elevation: 0.0,
      ),
      dividerTheme: const DividerThemeData(
        indent: HORIZONTAL_PADDING,
        endIndent: HORIZONTAL_PADDING,
        space: 0.0,
        color: Colors.white10,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.white30;
          }
          return DARK35;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return LIGHT1;
          } else if (states.contains(WidgetState.disabled)) {
            return Colors.white30;
          }
          return DARK4;
        }),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.all(4.0),
        radius: const Radius.circular(2.0),
        thumbColor: WidgetStateProperty.all(Colors.white12),
        interactive: true,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: HORIZONTAL_PADDING),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith<Color>(
        (Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return Colors.white30;
          } else if (states.contains(WidgetState.selected)) {
            return LIGHT1;
          }
          return Colors.white;
        },
      )),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: DARK3,
        contentTextStyle: TextStyle(color: Colors.white70),
        closeIconColor: Colors.white,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color>(
          (Set<WidgetState> states) {
            if (states.contains(WidgetState.disabled)) {
              return Colors.white30;
            } 
            return Colors.white10;
          },
        ),
      ),
    );

const TextStyle TEXT_HEADER = TextStyle(
  fontSize: 20.0,
  fontWeight: FontWeight.w800,
);

const TextStyle TEXT_HEADER_S = TextStyle(
  fontSize: 18.0,
  fontWeight: FontWeight.bold,
);

const TextStyle TEXT_BIG = TextStyle(
  fontSize: 22.0,
  fontWeight: FontWeight.bold,
);

const TextStyle TEXT_SUBTITLE = TextStyle(
  fontSize: 18.0,
  fontWeight: FontWeight.w300,
);

const TextStyle TEXT_SMALL_HEADLINE = TextStyle(
  fontSize: 13.0,
  fontWeight: FontWeight.normal,
);

const TextStyle TEXT_SMALL_SUBTITLE = TextStyle(
  fontSize: 13.0,
  fontWeight: FontWeight.w300,
);

extension TextStyleX on TextStyle {
  /// A method to underline a text with a customizable [distance] between the text
  /// and underline. The [color], [thickness] and [style] can be set
  /// as the decorations of a [TextStyle].
  TextStyle underlined({
    Color? underlineColor,
    Color? textColor,
    double distance = 1,
    double thickness = 1,
    TextDecorationStyle style = TextDecorationStyle.solid,
  }) {
    return copyWith(
      shadows: [
        Shadow(
          color: textColor ?? (color ?? Colors.black),
          offset: Offset(0, -distance),
        )
      ],
      color: Colors.transparent,
      decoration: TextDecoration.underline,
      decorationThickness: thickness,
      decorationColor: underlineColor ?? color,
      decorationStyle: style,
    );
  }
}
