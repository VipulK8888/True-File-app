import React, { createContext, useContext, useState, useEffect, useCallback } from 'react';
import { ApiService, getApiBaseUrl, setApiBaseUrl } from '../services/api';

const AuthContext = createContext(null);

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(() => {
    try {
      const saved = localStorage.getItem("truefile_admin_user");
      return saved ? JSON.parse(saved) : null;
    } catch {
      return null;
    }
  });

  const [backendUrl, setBackendUrlState] = useState(getApiBaseUrl());
  const [serverStatus, setServerStatus] = useState("checking"); // 'checking' | 'online' | 'offline'

  const checkServer = useCallback(async () => {
    setServerStatus("checking");
    const health = await ApiService.checkHealth();
    setServerStatus(health.online ? "online" : "offline");
    return health.online;
  }, []);

  useEffect(() => {
    checkServer();
    const interval = setInterval(checkServer, 30000); // Check every 30s
    return () => clearInterval(interval);
  }, [checkServer]);

  const updateBackendUrl = (url) => {
    const cleaned = setApiBaseUrl(url);
    setBackendUrlState(cleaned);
    checkServer();
  };

  const login = async (email, password) => {
    try {
      const res = await ApiService.login(email, password);
      if (res && res.status === "success") {
        // Enforce admin role check if present
        if (res.role && res.role !== "admin") {
          throw new Error("Access Denied: This portal is reserved for Police Administrators.");
        }
        const adminData = {
          name: res.name || "Police Administrator",
          email: res.email || email,
          role: res.role || "admin",
          profile_image: res.profile_image || "",
          loginTime: new Date().toISOString(),
        };
        setUser(adminData);
        localStorage.setItem("truefile_admin_user", JSON.stringify(adminData));
        if (res.token) {
          localStorage.setItem("truefile_admin_token", res.token);
        }
        return { success: true };
      } else {
        throw new Error(res.message || "Invalid credentials");
      }
    } catch (err) {
      return { success: false, error: err.message };
    }
  };

  const logout = () => {
    setUser(null);
    localStorage.removeItem("truefile_admin_user");
    localStorage.removeItem("truefile_admin_token");
  };

  return (
    <AuthContext.Provider
      value={{
        user,
        isAuthenticated: !!user,
        login,
        logout,
        backendUrl,
        updateBackendUrl,
        serverStatus,
        checkServer,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
};

export const useAuth = () => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error("useAuth must be used within an AuthProvider");
  }
  return context;
};

