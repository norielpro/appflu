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

## Estado de implementación
- Alta, edición y eliminación de tarjetas.
- Validación de 16 dígitos, titular y teléfono asociado.
- Filtros CUP, MLC y USD.
- Datos guardados localmente con Flutter Secure Storage.
- Acciones para copiar y compartir el número.
- Los números ficticios de la primera maqueta fueron retirados.

## Seguridad
- No almacenar PIN, claves, CVV ni datos de autenticación bancaria.
- El acceso con contraseña es opcional.
- Compartir únicamente cuando el usuario lo solicite de forma explícita.
- Mostrar una advertencia antes de compartir datos bancarios.
- La protección local de la aplicación no sustituye la seguridad de las aplicaciones bancarias.

## QR de Transfermóvil
La pantalla conserva el formato heredado como prueba, pero todavía no está certificado. Debe validarse con un QR oficial y una lectura real de Transfermóvil antes de considerarlo compatible.
