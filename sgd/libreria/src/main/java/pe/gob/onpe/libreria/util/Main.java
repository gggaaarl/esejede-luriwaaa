package pe.gob.onpe.libreria.util;

public class Main {

    public static void main(String[] args) {
        try {
            // 1. Obtener la instancia del Singleton
            Utility util = Utility.getInstancia();

            System.out.println("--- PRUEBA DE CIFRADO AES (Métodos: cifrar/descifrar) ---");
            String textoOriginal = "Dr3y123456";

            // Cifrar
            String textoCifrado = util.cifrar(textoOriginal, ConstantesSec.SGD_SECRET_KEY_PASSWORD);
            System.out.println("Texto Original: " + textoOriginal);
            System.out.println("Texto Cifrado (Hex): " + textoCifrado);

            // Descifrar
            String textoDescifrado = util.descifrar(textoCifrado, ConstantesSec.SGD_SECRET_KEY_PASSWORD);
            System.out.println("Texto Descifrado: " + textoDescifrado);

            // Validación
            if (textoOriginal.equals(textoDescifrado)) {
                System.out.println("✅ ÉXITO: El texto descifrado coincide con el original.");
            } else {
                System.out.println("❌ ERROR: Los textos no coinciden.");
            }

            System.out.println("\n--- PRUEBA DE CIFRADO AES/CBC (Métodos: codificaAES/decodificaAES) ---");
            // Nota: Estos métodos requieren una llave de exactamente 16, 24 o 32 caracteres
            // (bytes)
            String llave16Bytes = "1234567890123456";

            String cifradoCBC = util.codificaAES(textoOriginal, llave16Bytes);
            System.out.println("Cifrado CBC (Hex): " + cifradoCBC);

            String descifradoCBC = util.decodificaAES(cifradoCBC, llave16Bytes);
            System.out.println("Descifrado CBC: " + descifradoCBC);

        } catch (Exception e) {
            System.err.println("Ocurrió un error durante la prueba: " + e.getMessage());
            e.printStackTrace();
        }
    }
}