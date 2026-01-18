FROM eclipse-temurin:17-jdk

# Install iproute2 for tc (traffic control) utility
RUN apt-get update && \
    apt-get install -y iproute2 curl && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy the jar file
COPY target/target-demo-*.jar app.jar

# Expose the application port
EXPOSE 8080

# Add health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:8080/actuator/health || exit 1

# Run the application
ENTRYPOINT ["java", "-jar", "app.jar"]