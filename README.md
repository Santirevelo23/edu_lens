EduLens - Aplicación de Gestión de Documentos Académicos
Descripción
EduLens es una aplicación Flutter que permite capturar, organizar y analizar documentos académicos utilizando inteligencia artificial. La app genera embeddings de texto para encontrar documentos similares automáticamente.

Características Principales
Funcionalidades
Captura de documentos mediante cámara o galería

Reconocimiento de texto (OCR) automático

Generación de embeddings usando Gemini AI

Búsqueda de documentos similares basada en similitud semántica

Editor de texto integrado

Almacenamiento en la nube con Supabase

Filtrado inteligente (solo muestra documentos con >54% de similitud)

Inteligencia Artificial
Embeddings: Vectores de 768 dimensiones usando text-embedding-004

Búsqueda semántica: Comparación coseno entre documentos

Filtro automático: Solo recomendaciones relevantes (>54% similitud)

Instalación y Configuración
1. Clonar el Proyecto
bash
git clone https://github.com/Santirevelo23/edu_lens.git
cd edu_lens
2. Instalar Dependencias
bash
flutter pub get
4. Ejecutar aplicacion
flutter run
5. Configurar Variables de Entorno
Crear archivo .env en la raíz del proyecto:

.env

Agregar dentro de este
# Clave API de Google Gemini
GEMINI_API_KEY= ...

# Configuración Supabase
SUPABASE_URL= ...
SUPABASE_ANON_KEY= ... 

Las claves estan en el campus virtual

Uso de la Aplicación

Usuario con notas ya agregadas para verificar el uso de ia
Usuario: santi.revelo23@gmail.com
Contraseña: 1234

Flujo Principal
1. Autenticación
Registro o inicio de sesión con email y contraseña

2. Biblioteca de Documentos
// Pantalla principal con todos los documentos
// Acciones por documento:
- Tocar: Abrir editor
- Ícono eliminar: Eliminar documento y páginas
3. Captura de Documentos
// Botón flotante "Capturar"
- Toma foto con cámara
- O selecciona de galería
- Procesamiento automático:
  ✓ OCR del texto
  ✓ Generación de embedding
  ✓ Guardado en base de datos
4. Editor de Documentos
// Funcionalidades:
- Edición de título (tap en título → ícono lápiz)
- Edición de contenido OCR
- Visualización de imagen original
- Botón guardar (texto + regeneración embedding)
- Bombillo: Buscar documentos similares
5. Sistema de Recomendaciones
// Al presionar el bombillo (💡):
1. Obtiene embedding del documento actual
2. Busca documentos similares en la base de datos
3. Filtra (solo >54% similitud)
4. Muestra diálogo con resultados
5. Tap en resultado: Abre ese documento

Ejemplo de Flujo de Trabajo
Caso: Investigación sobre IA en Educación
Capturar documento "Impacto de IA en aprendizaje"

Abrir editor y editar texto si es necesario

Presionar bombillo para buscar similares

Sistema encuentra:

"Chatbots educativos" (76% similitud) ✅

"Realidad aumentada educativa" (69% similitud) ✅

"Energías renovables" (47% similitud) ❌ (filtrado).

