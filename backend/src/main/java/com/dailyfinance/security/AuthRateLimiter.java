package com.dailyfinance.security;

import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.text.Normalizer;
import java.time.Duration;
import java.util.Locale;
import java.util.regex.Pattern;

@Component
public class AuthRateLimiter {
    private static final Duration WINDOW = Duration.ofMinutes(5);
    private static final Pattern MARKS = Pattern.compile("\\p{M}+");
    private final Cache<String, Window> attempts = Caffeine.newBuilder()
            .maximumSize(50_000)
            .expireAfterWrite(WINDOW)
            .build();
    private final boolean trustLocalProxy;

    public AuthRateLimiter(@Value("${app.security.trust-local-proxy:false}") boolean trustLocalProxy) {
        this.trustLocalProxy = trustLocalProxy;
    }

    public void checkLogin(HttpServletRequest request, String username) {
        check("login:source:" + clientAddress(request), 30);
        String normalized = Normalizer.normalize(username.strip(), Normalizer.Form.NFKD)
                .toLowerCase(Locale.ROOT);
        check("login:username:" + MARKS.matcher(normalized).replaceAll(""), 5);
    }

    public void checkRegistration(HttpServletRequest request) {
        check("register:source:" + clientAddress(request), 10);
    }

    private String clientAddress(HttpServletRequest request) {
        String peer = request.getRemoteAddr();
        if (trustLocalProxy && ("127.0.0.1".equals(peer) || "::1".equals(peer)
                || "0:0:0:0:0:0:0:1".equals(peer))) {
            String forwarded = request.getHeader("X-Real-IP");
            if (forwarded != null && !forwarded.isBlank()) {
                return forwarded;
            }
        }
        return peer;
    }

    private void check(String key, int limit) {
        attempts.asMap().compute(key, (ignored, window) -> {
            long now = System.nanoTime();
            if (window == null || now - window.startedAt() >= WINDOW.toNanos()) {
                return new Window(now, 1);
            }
            if (window.count() >= limit) {
                long remaining = WINDOW.toNanos() - (now - window.startedAt());
                throw new LimitExceeded(Duration.ofNanos(remaining).toSeconds() + 1);
            }
            return new Window(window.startedAt(), window.count() + 1);
        });
    }

    private record Window(long startedAt, int count) {}

    public static class LimitExceeded extends RuntimeException {
        private final long retryAfterSeconds;

        public LimitExceeded(long retryAfterSeconds) {
            this.retryAfterSeconds = retryAfterSeconds;
        }

        public long retryAfterSeconds() {
            return retryAfterSeconds;
        }
    }
}
