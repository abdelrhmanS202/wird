package com.wird.app.wird_app.protection

/**
 * Single source of truth for social media package names and web domains
 * shared across SocialMediaGuardService, WerdAccessibilityService, and ProtectionChannelHandler.
 */
object SocialPackagesCatalog {
    val SOCIAL_PACKAGES: Set<String> = setOf(
        "com.instagram.android",
        "com.instagram.lite",
        "com.facebook.katana",
        "com.facebook.orca",
        "com.facebook.lite",
        "com.facebook.mlite",
        "com.zhiliaoapp.musically",
        "com.ss.android.ugc.trill",
        "com.zhiliao.musically",
        "com.google.android.youtube",
        "com.google.android.apps.youtube.music",
        "com.twitter.android",
        "com.twitter.android.lite",
        "com.snapchat.android",
        "com.reddit.frontpage",
        "com.pinterest",
        "com.instagram.barcelona", // Threads
        "com.netflix.mediaclient",
        "tv.twitch.android.app",
        "com.kwai.video"
    )

    val SOCIAL_DOMAINS: List<String> = listOf(
        "facebook.com", "fb.com", "m.facebook.com",
        "instagram.com", "tiktok.com",
        "youtube.com", "m.youtube.com", "youtu.be",
        "twitter.com", "x.com",
        "snapchat.com", "reddit.com", "threads.net",
        "pinterest.com", "twitch.tv", "netflix.com"
    )
}
