package com.dailyfinance.model;

import com.fasterxml.jackson.annotation.JsonIgnore;

import java.time.LocalDateTime;

public class User {
    public Long id;
    public String username;
    @JsonIgnore
    public String passwordHash;
    public String nickname;
    public Integer status;
    public LocalDateTime createdAt;
    public LocalDateTime updatedAt;
}
