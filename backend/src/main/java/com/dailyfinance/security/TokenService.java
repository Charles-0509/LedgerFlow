package com.dailyfinance.security;

import com.dailyfinance.mapper.AuthSessionMapper;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.util.HexFormat;
import java.util.concurrent.TimeUnit;
import java.util.regex.Pattern;

@Service
public class TokenService {
    private static final Pattern TOKEN_FORMAT = Pattern.compile("[0-9a-f]{64}");
    private final SecureRandom random = new SecureRandom();
    private final AuthSessionMapper sessions;

    public TokenService(AuthSessionMapper sessions) {
        this.sessions = sessions;
    }

    public String createToken(Long userId) {
        byte[] randomBytes = new byte[32];
        random.nextBytes(randomBytes);
        String token = HexFormat.of().formatHex(randomBytes);
        sessions.insert(digest(token), userId);
        return token;
    }

    public Long getUserId(String token) {
        return isValidFormat(token) ? sessions.findActiveUser(digest(token)) : null;
    }

    public void revoke(String token) {
        if (isValidFormat(token)) {
            sessions.delete(digest(token));
        }
    }

    @Scheduled(fixedDelay = 1, timeUnit = TimeUnit.HOURS)
    public void cleanupExpired() {
        sessions.deleteExpired();
    }

    private static boolean isValidFormat(String token) {
        return token != null && TOKEN_FORMAT.matcher(token).matches();
    }

    private static byte[] digest(String token) {
        try {
            return MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.US_ASCII));
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is unavailable", exception);
        }
    }
}
