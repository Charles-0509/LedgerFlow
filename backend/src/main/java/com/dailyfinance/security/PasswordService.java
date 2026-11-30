package com.dailyfinance.security;

import com.dailyfinance.common.BusinessException;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.text.Normalizer;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

@Service
public class PasswordService {
    private static final Set<String> COMMON_PASSWORDS = Set.of(
            "123456", "123456789012", "password1234", "password12345", "qwertyuiop12",
            "qwertyuiop123", "qwerty123456", "admin1234567", "letmein123456");
    private final BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();
    private final String missingUserHash = encoder.encode(UUID.randomUUID().toString());

    public String encodeNewPassword(String rawPassword, String username) {
        if (rawPassword.codePointCount(0, rawPassword.length()) < 12
                || rawPassword.getBytes(StandardCharsets.UTF_8).length > 72
                || rawPassword.indexOf(0) >= 0) {
            throw new BusinessException("密码至少需要 12 个字符，且 UTF-8 编码后不得超过 72 字节");
        }
        String comparable = normalize(rawPassword);
        if (COMMON_PASSWORDS.contains(comparable) || comparable.equals(normalize(username))
                || comparable.codePoints().allMatch(Character::isDigit)
                || comparable.codePoints().distinct().limit(2).count() < 2) {
            throw new BusinessException("密码过于常见或与用户名相同，请更换密码");
        }
        return encoder.encode(rawPassword);
    }

    public boolean matches(String rawPassword, String passwordHash) {
        return encoder.matches(rawPassword, passwordHash == null ? missingUserHash : passwordHash);
    }

    private static String normalize(String value) {
        return Normalizer.normalize(value, Normalizer.Form.NFKC).strip().toLowerCase(Locale.ROOT);
    }
}
