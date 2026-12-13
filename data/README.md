# Datos del estudio (Acceso restringido)

Los archivos originales (`BADS_EROS.xlsx` y el registro clínico quincenal longitudinal) contienen datos clínicos de participantes en tratamiento residencial y **no se distribuyen dentro de este repositorio** por confidencialidad y resguardo ético.

## Cómo conectar los datos localmente para reproducir los análisis

1. Solicite acceso institucional autorizado conforme a la sección *Disponibilidad de los datos* del manuscrito.
2. Defina las variables de entorno antes de ejecutar los scripts de R:
   - `EROS_MAESTRA_PATH`: ruta local a `BADS_EROS.xlsx`.
   - `EROS_REGISTRO_PATH`: ruta local al archivo Excel del registro quincenal (hoja `EROS`).
   - `EROS_RLIB_PATH` (opcional): ruta a una biblioteca R local si no usa las librerías del sistema.
3. Verifique la integridad de sus archivos contra las huellas SHA-256 registradas en `provenance/manifests/dataset_fingerprints.csv`.
4. La carpeta `data/synthetic/` contiene únicamente un fixture sintético no clínico para pruebas unitarias e integración automatizadas.
