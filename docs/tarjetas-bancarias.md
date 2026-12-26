# Tarjetas bancarias en GuarDatos

## Categorías iniciales
- BANDEC
- BPA
- Banco Metropolitano
- Tarjeta Clásica (USD)
- Tarjeta Tropical (USD)

## Monedas
- CUP
- MLC
- USD

Cada tarjeta se relacionará con un cliente y un número de teléfono para notificaciones. El número bancario tendrá 16 dígitos.

## Diseño
La propuesta visual toma como referencia los colores documentados para las tarjetas cubanas: BANDEC rojo cardenal; BPA verde oscuro; Banco Metropolitano verde claro. Los tonos son una guía visual, no una reproducción oficial de marca.

## Transfermóvil / QR
La información pública consultada indica que el QR de transferencia de Transfermóvil (identificado con el logotipo de ETECSA) permite al remitente recuperar el número de tarjeta y el móvil de notificación. No se encontró una especificación pública fiable del contenido/codificación del QR. Por eso GuarDatos no debe generar un QR supuestamente compatible hasta validar el formato con un QR oficial de prueba o documentación de ETECSA/Transfermóvil.

## Seguridad
- No almacenar PIN, claves, CVV ni datos de autenticación bancaria.
- Cifrar los datos personales y tarjetas en el dispositivo.
- Compartir únicamente cuando el usuario lo solicite de forma explícita.
- Mostrar una advertencia antes de compartir datos bancarios.
- Los números usados en la pantalla inicial son ficticios y solo sirven para demostrar el diseño.
