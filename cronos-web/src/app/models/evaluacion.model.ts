export interface Evaluacion {
  idEvaluacion?: number;
  idAprendiz: number;
  idInstructor: number;
  fecha: string;
  tipoEvaluacion: string;
  nota: number;
  resultado?: string;
  observaciones?: string;
}

export interface SeguimientoAprendiz {
  idAprendiz: number;
  aprendiz: string;
  evaluaciones: number;
  promedio: number;
  sesionesCompletadas: number;
  indicePreparacion: number | null;
  estado: string | null;
  areasPendientes: string | null;
}