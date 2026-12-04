import 'package:flutter/material.dart';

/// Centralized color palette for Ravishing Art Hub / Student Portal.
/// Mode: Light Mode (Warm Cream & Terracotta Editorial Theme).
/// All colors, gradients, and shadows across the entire application live here.
class AppColors {
  AppColors._();

  // =========================================================================
  // 1. BRAND & PRIMARY COLORS
  // =========================================================================
  /// Primary Brand (Terracotta) - Buttons, active tabs, links, avatars, focus borders
  static const Color primary = Color(0xFFC4431D);
  static const Color primaryColor = Color(0xFFC4431D);
  static const Color primaryCoral = Color(0xFFC4431D);
  static const Color terracotta = Color(0xFFC4431D);
  static const Color navPillAccent = Color(0xFFC4431D);

  /// Deep Terracotta (Maroon) - Gradient start, badge text, active labels
  static const Color terracottaDark = Color(0xFF942008);
  static const Color activeColor = Color(0xFF942008);
  static const Color brandBrown = Color(0xFF942008);
  static const Color brandColor = Color(0xFF942008);
  static const Color pillPeachText = Color(0xFF942008);
  static const Color brandMahogany = Color(0xFF942008);

  /// Hover / Pressed State
  static const Color primaryDark = Color(0xFFB53310);
  static const Color hoverPressed = Color(0xFFB53310);

  /// Vibrant Orange - Gradient end, notification badges, highlights
  static const Color primaryOrange = Color(0xFFEA580C);

  /// Coral Accent - Secondary highlights, indicator dots
  static const Color primaryLight = Color(0xFFE86034);
  static const Color coralAccent = Color(0xFFE86034);

  /// Warm Earthy Accents
  static const Color terracottaDeep = Color(0xFF9A3412);
  static const Color accentRoseTerracotta = Color(0xFFC4431D);
  static const Color brownDeep = Color(0xFF78350F);

  /// Radiant Rose Gold Metallic - Badges, trophies & milestone stars
  static const Color roseGold = Color(0xFFD4A373);
  static const Color gold = Color(0xFF8B6A36);
  static const Color goldDark = Color(0xFF936A22);

  /// Coastal Artisan Teal / Sage - Creative dimension accents
  static const Color sageTeal = Color(0xFF43877F);
  static const Color sageTealDark = Color(0xFF0F2520);
  static const Color sageTealLight = Color(0xFFE7F3F1);
  static const Color sageTealMedium = Color(0xFF2E8B75);

  // =========================================================================
  // 2. BACKGROUNDS & SURFACES
  // =========================================================================
  /// Main App Background (White)
  static const Color cream = Color(0xFFFFFFFF);
  static const Color bgColor = Color(0xFFFFFFFF);
  static const Color bgLight = Color(0xFFFFFFFF);
  static const Color creamSoft = Color(0xFFFFFFFF);
  static const Color creamWarm = Color(0xFFFFFFFF);
  static const Color bgNav = Color(0xFFFFFFFF);

  /// Background Dot Pattern (1.5px dots spaced at 24px)
  static const Color dotPattern = Color(0xFFE2DED4);

  /// Card / Modal / Header Surface (#FFFFFF)
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color cardColor = Color(0xFFFFFFFF);
  static const Color white = Color(0xFFFFFFFF);

  /// Input Field Background (#FCFAF7)
  static const Color inputBg = Color(0xFFFCFAF7);
  static const Color surfaceIvory = Color(0xFFFCFAF7);

  /// Soft Peach Highlight/Tag (#FDE5D6) - Level badges L0/L1/L2/L3, icon boxes
  static const Color accentPeach = Color(0xFFFDE5D6);
  static const Color pillPeachBg = Color(0xFFFDE5D6);
  static const Color navPillBg = Color(0xFFFDE5D6);
  static const Color accentRoseGold = Color(0xFFFDE5D6);
  static const Color accentColor = Color(0xFFFDE5D6);
  static const Color surfaceMuted = Color(0xFFFDE5D6);
  static const Color pillSyllabusBg = Color(0xFFFDE5D6);

  /// Light Peach Hover/Banner (#FFF5EE)
  static const Color lightPeachBanner = Color(0xFFFFF5EE);
  static const Color surfaceWarm = Color(0xFFFFF5EE);
  static const Color sectionTint = Color(0xFFFFF5EE);
  static const Color softSand = Color(0xFFFFF5EE);

  /// Dark Hero Surface (Intro) (#14110F) & Text on Dark (#F6F1E8)
  static const Color darkHeroSurface = Color(0xFF14110F);
  static const Color textOnDark = Color(0xFFF6F1E8);
  static const Color bgDark = Color(0xFF14110F);
  static const Color surfaceDark = Color(0xFF14110F);
  static const Color navyCard = Color(0xFF14110F);
  static const Color slate950 = Color(0xFF14110F);
  static const Color slate900 = Color(0xFF1C1917);
  static const Color slate800 = Color(0xFF292524);
  static const Color slate700 = Color(0xFF292524);
  static const Color slate600 = Color(0xFF57534E);
  static const Color slate500 = Color(0xFF78716C);
  static const Color slate400 = Color(0xFFA8A29E);
  static const Color slate300 = Color(0xFFD6D3D1);
  static const Color slate200 = Color(0xFFECDCCB);
  static const Color slate150 = Color(0xFFE7E5E4);
  static const Color slate100 = Color(0xFFFFF5EE);
  static const Color softSurface = Color(0xFFFCFAF7);
  static const Color softCanvas = Color(0xFFFCFAF7);

  /// Extended Dark / Secondary Accents
  static const Color richCharcoal = Color(0xFF14110F);
  static const Color charcoalWarm = Color(0xFF14110F);
  static const Color charcoalDeep = Color(0xFF14110F);
  static const Color charcoalUmber = Color(0xFF292524);
  static const Color charcoalBrown = Color(0xFF292524);
  static const Color espressoDeep = Color(0xFF1C1917);
  static const Color plumDeep = Color(0xFF3E1938);
  static const Color resinSlate = Color(0xFF1F2421);
  static const Color inkEspresso = Color(0xFF1C1917);
  static const Color mutedInk = Color(0xFF57534E);
  static const Color mutedWarm = Color(0xFF78716C);
  static const Color peachGold = Color(0xFFFDE5D6);
  static const Color accentGold = Color(0xFFFFD7A8);
  static const Color accentPurple = Color(0xFF8B5CF6);
  static const Color accentRose = Color(0xFFE2D0DA);
  static const Color indigoDeep = Color(0xFF1E1B4B);
  static const Color purpleDeep = Color(0xFF4C1D95);
  static const Color purpleMidnight = Color(0xFF3B0764);
  static const Color purpleRoyal = Color(0xFF3B1E78);
  static const Color purpleVibrant = Color(0xFF7E22CE);
  static const Color purpleBg = Color(0xFFF3E8FF);
  static const Color accentPlum = Color(0xFF5A2D5C);

  // =========================================================================
  // 3. BORDERS & DIVIDERS
  // =========================================================================
  /// Card & Input Border (#ECDCCB)
  static const Color border = Color(0xFFECDCCB);
  static const Color borderColor = Color(0xFFECDCCB);
  static const Color borderWarmSand = Color(0xFFECDCCB);

  /// Badge / Pill Border (#F5DED0)
  static const Color badgeBorder = Color(0xFFF5DED0);
  static const Color borderLight = Color(0xFFF5DED0);

  /// Divider / Separator Line (#E7E5E4)
  static const Color divider = Color(0xFFE7E5E4);
  static const Color borderSoft = Color(0xFFE7E5E4);

  /// Default Form Input Border (#D6D3D1)
  static const Color inputBorder = Color(0xFFD6D3D1);
  static const Color borderWarm = Color(0xFFD6D3D1);
  static const Color borderDark = Color(0xFF292524);

  // =========================================================================
  // 4. TEXT COLORS
  // =========================================================================
  /// Headings / Primary Text (#1C1917)
  static const Color textPrimary = Color(0xFF1C1917);
  static const Color textColor = Color(0xFF1C1917);
  static const Color espresso = Color(0xFF1C1917);
  static const Color textDark = Color(0xFF1C1917);
  static const Color textBlack = Color(0xFF1C1917);

  /// Body Text (#292524)
  static const Color textBody = Color(0xFF292524);
  static const Color espressoDark = Color(0xFF292524);
  static const Color espressoMedium = Color(0xFF292524);

  /// Secondary / Subtitle Text (#57534E)
  static const Color textSecondary = Color(0xFF57534E);
  static const Color cocoaDark = Color(0xFF57534E);
  static const Color pillSyllabusText = Color(0xFF57534E);

  /// Muted / Captions (#78716C)
  static const Color textMuted = Color(0xFF78716C);
  static const Color mutedColor = Color(0xFF78716C);
  static const Color cocoa = Color(0xFF78716C);

  /// Input Placeholder (#A8A29E)
  static const Color textPlaceholder = Color(0xFFA8A29E);
  static const Color textSubtle = Color(0xFFA8A29E);

  /// Text on Primary Buttons (#FFFFFF)
  static const Color textLight = Color(0xFFFFFFFF);
  static const Color cinnamon = Color(0xFFEA580C);

  // =========================================================================
  // 5. NAVIGATION PILLS & BADGES
  // =========================================================================
  static const Color pillInStudioBg = Color(0xFFECFDF5);
  static const Color pillInStudioDot = Color(0xFF059669);
  static const Color pillInStudioText = Color(0xFF059669);

  static const Color pillGoldBg = Color(0xFFFFFBEB);
  static const Color pillGoldText = Color(0xFFD97706);

  // =========================================================================
  // 6. STATUS / ALERT COLORS
  // =========================================================================
  /// Success: #059669 (Light BG: #ECFDF5 | Border: #A7F3D0)
  static const Color success = Color(0xFF059669);
  static const Color successGreen = Color(0xFF059669);
  static const Color successLight = Color(0xFF059669);
  static const Color accentGreen = Color(0xFF059669);
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldText = Color(0xFF059669);
  static const Color emeraldDeep = Color(0xFF059669);
  static const Color emeraldBright = Color(0xFF059669);
  static const Color emeraldMint = Color(0xFF4ADE80);
  static const Color emeraldMintLight = Color(0xFF86EFAC);
  static const Color emeraldMintBg = Color(0xFFECFDF5);
  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color successBg = Color(0xFFECFDF5);
  static const Color successBgSoft = Color(0xFFECFDF5);
  static const Color emeraldBorder = Color(0xFFA7F3D0);
  static const Color successBorder = Color(0xFFA7F3D0);

  /// Warning / Gold: #D97706 (Light BG: #FFFBEB | Border: #FDE68A)
  static const Color amber = Color(0xFFD97706);
  static const Color amberVibrant = Color(0xFFD97706);
  static const Color amberDeep = Color(0xFFD97706);
  static const Color amberDark = Color(0xFFD97706);
  static const Color amberLight = Color(0xFFD97706);
  static const Color amberGold = Color(0xFFFBBF24);
  static const Color amberGoldLight = Color(0xFFFCD34D);
  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color amberBgSoft = Color(0xFFFFFBEB);
  static const Color amberBgLight = Color(0xFFFFFBEB);
  static const Color amberBgWarm = Color(0xFFFFF5EE);
  static const Color amberBorder = Color(0xFFFDE68A);
  static const Color amberBorderLight = Color(0xFFFDE68A);

  /// Error / Danger: #E11D48 (Light BG: #FEF2F2 | Border: #FECACA)
  static const Color error = Color(0xFFE11D48);
  static const Color errorLight = Color(0xFFE11D48);
  static const Color errorSoft = Color(0xFFFCA5A5);
  static const Color rose = Color(0xFFE11D48);
  static const Color roseText = Color(0xFFE11D48);
  static const Color errorBg = Color(0xFFFEF2F2);
  static const Color errorBgSoft = Color(0xFFFEF2F2);
  static const Color errorBgLight = Color(0xFFFEF2F2);
  static const Color roseBg = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);
  static const Color errorBorderSoft = Color(0xFFFECACA);
  static const Color roseBorder = Color(0xFFFECACA);

  /// Info: #0284C7 (Light BG: #E0F2FE)
  static const Color info = Color(0xFF0284C7);
  static const Color infoBlue = Color(0xFF0284C7);
  static const Color infoRoyal = Color(0xFF0284C7);
  static const Color infoBg = Color(0xFFE0F2FE);
  static const Color infoBgSoft = Color(0xFFE0F2FE);
  static const Color infoRoyalBg = Color(0xFFE0F2FE);
  static const Color infoBorder = Color(0xFFBAE6FD);

  /// Brand OAuth Logins (Google)
  static const Color googleBlue = Color(0xFF4285F4);
  static const Color googleRed = Color(0xFFEA4335);
  static const Color googleYellow = Color(0xFFFBBC05);
  static const Color googleGreen = Color(0xFF34A853);

  // =========================================================================
  // 7. SHADOWS & OVERLAYS
  // =========================================================================
  static const Color darkOverlay = Color(0x9914110F);
  static const Color darkOverlayHeavy = Color(0xCC14110F);

  /// Card Shadow: crisp two-layer warm shadow for white surfaces
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color.fromRGBO(90, 55, 20, 0.10),
      offset: Offset(0, 8),
      blurRadius: 24,
    ),
    BoxShadow(
      color: Color.fromRGBO(90, 55, 20, 0.04),
      offset: Offset(0, 2),
      blurRadius: 6,
    ),
  ];

  /// Input / Small Shadow: subtle warm elevation
  static const List<BoxShadow> smallShadow = [
    BoxShadow(
      color: Color.fromRGBO(90, 55, 20, 0.08),
      offset: Offset(0, 4),
      blurRadius: 12,
    ),
    BoxShadow(
      color: Color.fromRGBO(90, 55, 20, 0.03),
      offset: Offset(0, 1),
      blurRadius: 3,
    ),
  ];

  // =========================================================================
  // 8. GRADIENTS
  // =========================================================================
  /// Primary Button Gradient: #942008 -> #C4431D -> #EA580C (Left to Right)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF942008), Color(0xFFC4431D), Color(0xFFEA580C)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF942008), Color(0xFFC4431D), Color(0xFFEA580C)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFD4A373), Color(0xFFC4431D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
