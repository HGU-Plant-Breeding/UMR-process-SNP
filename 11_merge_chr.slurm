#!/bin/bash
##Name of Job
#SBATCH --job-name=merge
##maximum run time, can be left out since there is no time limit defined on the cluster
##SBATCH --time=1:00:00
##number of servers used
#SBATCH --nodes=1
##number of allowed tasks per node
#SBATCH --ntasks-per-node=1
##number of cpus used on each server
#SBATCH --cpus-per-task=12
##amount of mem per cpu
##SBATCH --mem-per-cpu=8G
##Which partition standard, all, gpu or bigmem
#SBATCH --partition=bigmem
##direct job to specific node in partition
##SBATCH -w=default-7
##Array
##SBATCH --array=1-22
##Where to write the log file and how to call it
## %j jobnumber %x name, %a for array
#SBATCH -o ../logs/%x_%j.log

BASED=/mnt/work_data/max/umr
IND=${BASED}/filtered_vcf2
WD=${BASED}/merged

echo "***Loading gatk***"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate /mnt/tools/gatk

cd ${WD}

gatk GatherVcfs -I ${IND}/chr01_filt.vcf.gz \
-I ${IND}/chr02_filt.vcf.gz \
-I ${IND}/chr03_filt.vcf.gz \
-I ${IND}/chr04_filt.vcf.gz \
-I ${IND}/chr05_filt.vcf.gz \
-I ${IND}/chr06_filt.vcf.gz \
-I ${IND}/chr07_filt.vcf.gz \
-I ${IND}/chr08_filt.vcf.gz \
-I ${IND}/chr09_filt.vcf.gz \
-I ${IND}/chr10_filt.vcf.gz \
-I ${IND}/chr11_filt.vcf.gz \
-I ${IND}/chr12_filt.vcf.gz \
-I ${IND}/chr13_filt.vcf.gz \
-I ${IND}/chr14_filt.vcf.gz \
-I ${IND}/chr15_filt.vcf.gz \
-I ${IND}/chr16_filt.vcf.gz \
-I ${IND}/chr17_filt.vcf.gz \
-I ${IND}/chr18_filt.vcf.gz \
-I ${IND}/chr19_filt.vcf.gz \
-I ${IND}/chrUn_filt.vcf.gz \
-O ${WD}/Ries_allchr_filt.vcf.gz

echo "***Loading vcftools***"
source ~/miniconda3/etc/profile.d/conda.sh
conda deactivate
conda activate /mnt/tools/vcftools

vcftools --gzvcf Ries_allchr_filt.vcf.gz --depth --out Ries_allchr_filt

vcftools --gzvcf Ries_allchr_filt.vcf.gz --site-depth --out Ries_allchr_filt

vcftools --gzvcf Ries_allchr_filt.vcf.gz --out Ries_allchr_filt --site-mean-depth

vcftools --gzvcf Ries_allchr_filt.vcf.gz --out Ries_allchr_filt --geno-depth
