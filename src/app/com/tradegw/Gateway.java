package com.tradegw;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import com.tradegw.pricing.PriceEngine;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.Properties;
import java.util.concurrent.Executors;

/** trade-gateway: tiny quote service used in the java-deploy-l2-lab. */
public final class Gateway {
    private static final DateTimeFormatter TS = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss.SSS");
    private static final String VERSION = System.getProperty("app.version", "unknown");

    static void log(String level, String msg) {
        System.out.printf("%s %-5s [%s] %s%n", LocalDateTime.now().format(TS), level,
                Thread.currentThread().getName(), msg);
        System.out.flush();
    }

    public static void main(String[] args) {
        log("INFO", "Starting trade-gateway " + VERSION + " on Java " + System.getProperty("java.version")
                + " (pid " + ProcessHandle.current().pid() + ")");

        String cfgPath = System.getProperty("config", "/etc/trade-gateway/app.properties");
        Properties cfg = new Properties();
        try (InputStream in = Files.newInputStream(Path.of(cfgPath))) {
            cfg.load(in);
        } catch (IOException e) {
            log("ERROR", "Cannot read config " + cfgPath + ": " + e.getClass().getName() + ": " + e.getMessage());
            log("ERROR", "Startup aborted (exit 2)");
            System.exit(2);
        }

        int port = Integer.parseInt(cfg.getProperty("server.port", "8080").trim());
        String env = cfg.getProperty("gateway.env", "UNKNOWN").trim();
        int spread = Integer.parseInt(cfg.getProperty("pricing.spread_bps", "10").trim());

        HttpServer server;
        try {
            server = HttpServer.create(new InetSocketAddress(port), 0);
        } catch (IOException e) {
            log("ERROR", "Cannot bind port " + port + ": " + e.getClass().getName() + ": " + e.getMessage());
            log("ERROR", "Startup aborted (exit 1)");
            System.exit(1);
            return;
        }

        server.createContext("/health", ex -> reply(ex, 200,
                "{\"status\":\"UP\",\"version\":\"" + VERSION + "\",\"env\":\"" + env
                + "\",\"java\":\"" + System.getProperty("java.version") + "\"}"));

        server.createContext("/price", ex -> {
            String q = ex.getRequestURI().getQuery();
            String sym = (q != null && q.startsWith("sym=")) ? q.substring(4).toUpperCase() : "";
            try {
                double[] p = new PriceEngine(spread).quote(sym);   // class from pricing-lib.jar
                if (p == null) {
                    reply(ex, 404, "{\"error\":\"unknown symbol " + sym + "\"}");
                } else {
                    reply(ex, 200, "{\"sym\":\"" + sym + "\",\"bid\":" + p[0] + ",\"ask\":" + p[1] + "}");
                }
            } catch (Throwable t) {
                log("ERROR", "GET /price?sym=" + sym + " failed: " + t);
                for (StackTraceElement el : t.getStackTrace()) System.out.println("\tat " + el);
                if (t.getCause() != null) System.out.println("Caused by: " + t.getCause());
                System.out.flush();
                reply(ex, 500, "{\"error\":\"internal error\"}");
            }
        });

        server.setExecutor(Executors.newFixedThreadPool(4));
        server.start();
        log("INFO", "Listening on port " + port + " (env=" + env + ", spread_bps=" + spread + ")");

        Runtime.getRuntime().addShutdownHook(new Thread(() -> {
            log("INFO", "SIGTERM received, stopping HTTP server");
            server.stop(1);
        }, "shutdown"));
    }

    private static void reply(HttpExchange ex, int code, String body) throws IOException {
        byte[] b = (body + "\n").getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "application/json");
        ex.sendResponseHeaders(code, b.length);
        try (OutputStream os = ex.getResponseBody()) { os.write(b); }
    }
}
