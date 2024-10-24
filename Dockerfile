# Use an official Node.js runtime as a parent image
FROM node:20.12-alpine
 
# Set the working directory in the container
WORKDIR /app
 
# Copy package.json and tsconfig into the working directory
COPY package.json ./
COPY / ./

# Install production dependencies
RUN npm install

# Expose the port the app runs on
EXPOSE 9000
 
# Set the command to run the application
CMD ["npm", "start"]