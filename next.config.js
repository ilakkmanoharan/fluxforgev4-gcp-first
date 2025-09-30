/** @type {import('next').NextConfig} */
const nextConfig = {
    reactStrictMode: true,
    env: {
      NEXT_PUBLIC_GCP_PROJECT_ID: process.env.GCP_PROJECT_ID,
      NEXT_PUBLIC_GCS_BUCKET_NAME: process.env.GCS_BUCKET_NAME,
      NEXT_PUBLIC_OPENAI_API_KEY: process.env.OPENAI_API_KEY,
    },
  };
  
  module.exports = nextConfig;
  