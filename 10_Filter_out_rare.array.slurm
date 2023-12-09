#!/bin/bash
##Name of Job
#SBATCH --job-name=filter2
##maximum run time, can be left out since there is no time limit defined on the cluster
##SBATCH --time=1:00:00
##number of servers used
#SBATCH --nodes=1
##number of allowed tasks per node
#SBATCH --ntasks-per-node=1
##number of cpus used on each server
#SBATCH --cpus-per-task=8
##amount of mem per cpu
##SBATCH --mem-per-cpu=2G
##Which partition standard, all, gpu or bigmem
#SBATCH --partition=all
##direct job to specific node in partition
##SBATCH -w=default-7
##Array
#SBATCH --array=1-22
##Where to write the log file and how to call it
## %j jobnumber %x name, %a for array
#SBATCH -o ../logs/filter2a/%x_%j_%a.log

BASED=/mnt/work_data/max/umr
WD=${BASED}/filtered_vcf_a
SEEDFILE=${BASED}/ref/PN40024.v4.REF.intervalls
SEED=$(awk "NR==$SLURM_ARRAY_TASK_ID" $SEEDFILE | cut -f 1)

echo "***Loading gatk and samtools***"
source ~/miniconda3/etc/profile.d/conda.sh
conda activate /mnt/tools/vcftools

cd ${WD}

vcftools --gzvcf ${BASED}/flag_vcf_1a/${SEED}_flagfilt.vcf.gz --recode --remove-filtered-all --stdout | bgzip > ${WD}/${SEED}_filt.vcf.gz
tabix -p vcf ${WD}/${SEED}_filt.vcf.gz
