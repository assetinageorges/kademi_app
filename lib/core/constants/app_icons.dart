// app_icons.dart  ← fichier renommé
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter/material.dart';

class AppIcons {
  AppIcons._();

  // Navigation
  static const IconData home        = LucideIcons.home;
  static const IconData search      = LucideIcons.search;
  static const IconData profile     = LucideIcons.user;
  static const IconData settings    = LucideIcons.settings;
  static const IconData back        = LucideIcons.arrowLeft;
  static const IconData close       = LucideIcons.x;

  // Social
  static const IconData like        = LucideIcons.heart;
  static const IconData eye         = LucideIcons.eye;
  static const IconData pin         = LucideIcons.pin;
  static const IconData image       = LucideIcons.image;
  static const IconData attachment  = LucideIcons.paperclip;

  // Chat & Délégué
  static const IconData chatGroups    = LucideIcons.users;
  static const IconData send          = LucideIcons.send;
  static const IconData officialBadge = LucideIcons.badgeCheck;

  // Campus
  static const IconData university  = LucideIcons.graduationCap;
  static const IconData calendar    = LucideIcons.calendar;
  static const IconData event       = LucideIcons.calendarPlus;
  static const IconData announcement = LucideIcons.megaphone;
  static const IconData association = LucideIcons.building2;

  // Actions
  static const IconData bell        = LucideIcons.bell;
  static const IconData logout      = LucideIcons.logOut;
  static const IconData add         = LucideIcons.plus;
  static const IconData more        = LucideIcons.moreHorizontal;
}