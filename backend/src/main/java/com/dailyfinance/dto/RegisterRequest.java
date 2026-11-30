package com.dailyfinance.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public class RegisterRequest {
    @NotBlank(message = "用户名不能为空")
    @Size(min = 3, max = 30, message = "用户名长度应为 3-30 位")
    public String username;

    @NotBlank(message = "密码不能为空")
    public String password;

    @Size(max = 50, message = "昵称最多 50 个字符")
    public String nickname;
}
