#!/bin/bash
# Compila un archivo .jrxml a .jasper
# Uso: ./compilar.sh reports/HOJA_RUTA.jrxml
#      ./compilar.sh reports/TDR10.jrxml

JRXML=$1
if [ -z "$JRXML" ]; then
    echo "Uso: $0 <archivo.jrxml>"
    exit 1
fi

JASPER=${JRXML%.jrxml}.jasper
DIR="web"

if [ ! -f "$DIR/src/main/webapp/$JRXML" ]; then
    echo "Error: No se encuentra $DIR/src/main/webapp/$JRXML"
    exit 1
fi

cd "$DIR"
CP=$(find target/tramitedoc-web-1.0/WEB-INF/lib -name "*.jar" 2>/dev/null | tr '\n' ':')
CP="$CP:target/tramitedoc-web-1.0/WEB-INF/classes"
CP="$CP:/home/daregu/.m2/repository/javax/servlet/servlet-api/2.5/servlet-api-2.5.jar"

if [ ! -f /tmp/CompileJasper.class ]; then
    cat > /tmp/CompileJasper.java << 'JAVA'
import net.sf.jasperreports.engine.JasperCompileManager;
public class CompileJasper {
    public static void main(String[] args) throws Exception {
        JasperCompileManager.compileReportToFile(args[0], args[1]);
    }
}
JAVA
    javac -cp "$CP" /tmp/CompileJasper.java -d /tmp/
fi

java -cp "$CP:/tmp/" CompileJasper "src/main/webapp/$JRXML" "src/main/webapp/$JASPER" && echo "✓ Compilado: $JASPER"
