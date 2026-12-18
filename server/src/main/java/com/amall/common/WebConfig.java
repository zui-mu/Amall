package com.amall.common;

import java.nio.file.Path;
import java.util.Arrays;
import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class WebConfig implements WebMvcConfigurer {

    private final String imagesRoot;
    private final List<String> allowedOrigins;

    public WebConfig(
            @Value("${amall.images.root}") String imagesRoot,
            @Value("${amall.cors.allowed-origins:}") String allowedOrigins) {
        this.imagesRoot = imagesRoot;
        this.allowedOrigins = Arrays.stream(allowedOrigins.split(","))
                .map(String::trim)
                .filter(origin -> !origin.isEmpty())
                .toList();
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        Path root = Path.of(imagesRoot).toAbsolutePath().normalize();
        registerDirectory(registry, "/images/products/**", root.resolve("products"));
        registerDirectory(registry, "/images/categories/**", root.resolve("categories"));
        registerDirectory(registry, "/images/banners/**", root.resolve("banners"));
    }

    @Override
    public void addCorsMappings(CorsRegistry registry) {
        if (allowedOrigins.isEmpty()) {
            return;
        }
        String[] origins = allowedOrigins.toArray(String[]::new);
        registry.addMapping("/api/**")
                .allowedOrigins(origins)
                .allowedMethods("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS")
                .allowedHeaders(
                        "Accept", "Content-Type", "Authorization", "X-Requested-With")
                .maxAge(3600);
        registry.addMapping("/images/**")
                .allowedOrigins(origins)
                .allowedMethods("GET", "HEAD")
                .allowedHeaders("Accept")
                .maxAge(3600);
    }

    private void registerDirectory(ResourceHandlerRegistry registry, String pattern, Path directory) {
        String location = directory.toUri().toString();
        if (!location.endsWith("/")) {
            location = location + "/";
        }
        registry.addResourceHandler(pattern).addResourceLocations(location);
    }
}
