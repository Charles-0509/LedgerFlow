package com.dailyfinance.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public class LoginRequest {
    @NotBlank(message = "用户名不能为空")
    @Size(max = 50, message = "用户名最多 50 个字符")
    public String username;

    @NotBlank(message = "密码不能为空")
    @Size(max = 256, message = "用户名或密码错误")
    public String password;
}
